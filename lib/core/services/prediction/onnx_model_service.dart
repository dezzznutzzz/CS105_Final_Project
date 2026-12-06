import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../../../models/model_metadata.dart';

class OnnxModelException implements Exception {
  const OnnxModelException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OnnxModelOutput {
  const OnnxModelOutput({required this.label, required this.probabilities});

  final String label;
  final List<double> probabilities;
}

/// Owns one reusable ONNX Runtime session and all per-run native tensors.
class OnnxModelService {
  OnnxModelService({OnnxRuntime? runtime})
    : _runtime = runtime ?? OnnxRuntime();

  static final instance = OnnxModelService();
  static const _metadataAsset = ModelMetadata.assetPath;
  static const _labelOutputName = 'label';
  static const _probabilityOutputName = 'probabilities';

  final OnnxRuntime _runtime;
  Future<ModelMetadata>? _metadataFuture;
  Future<OrtSession>? _sessionFuture;
  Completer<void>? _activeRun;
  bool _closed = false;

  Future<ModelMetadata> get metadata async {
    final pending = _metadataFuture ??= _readMetadata();
    try {
      return await pending;
    } catch (_) {
      if (identical(_metadataFuture, pending)) _metadataFuture = null;
      rethrow;
    }
  }

  Future<ModelMetadata> _readMetadata() async {
    try {
      return ModelMetadata.fromJson(
        await rootBundle.loadString(_metadataAsset),
      );
    } catch (_) {
      throw const OnnxModelException(
        'The model metadata could not be read. Check the bundled model files and retry.',
      );
    }
  }

  Future<OrtSession> _session() async {
    if (_closed) {
      throw const OnnxModelException('The on-device model session is closed.');
    }
    final pending = _sessionFuture ??= _createSession();
    try {
      return await pending;
    } catch (_) {
      if (identical(_sessionFuture, pending)) _sessionFuture = null;
      rethrow;
    }
  }

  Future<OrtSession> _createSession() async {
    OrtSession? session;
    try {
      final model = await metadata;
      session = await _runtime.createSessionFromAsset(
        model.modelAsset,
        options: OrtSessionOptions(
          providers: const [OrtProvider.CPU],
          intraOpNumThreads: 2,
          interOpNumThreads: 1,
        ),
      );
      await _validateRuntimeContract(session, model);
      if (_closed) {
        await session.close();
        session = null;
        throw const OnnxModelException('The model session was closed.');
      }
      return session;
    } on OnnxModelException {
      if (session != null) await session.close();
      rethrow;
    } catch (_) {
      if (session != null) await session.close();
      throw const OnnxModelException(
        'The on-device model could not be initialized. Check the model file and supported ONNX operators, then retry.',
      );
    }
  }

  Future<void> _validateRuntimeContract(
    OrtSession session,
    ModelMetadata metadata,
  ) async {
    final expectedInputs = metadata.onnxInputs
        .map((item) => item['name']!)
        .toSet();
    if (session.inputNames.toSet().difference(expectedInputs).isNotEmpty ||
        expectedInputs.difference(session.inputNames.toSet()).isNotEmpty) {
      throw const OnnxModelException(
        'The ONNX model input names do not match its metadata.',
      );
    }
    if (session.outputNames.toSet().difference({
          _labelOutputName,
          _probabilityOutputName,
        }).isNotEmpty ||
        session.outputNames.toSet().length != 2 ||
        !session.outputNames.contains(_labelOutputName) ||
        !session.outputNames.contains(_probabilityOutputName)) {
      throw const OnnxModelException(
        'The ONNX model output contract is unexpected.',
      );
    }

    final inputs = await session.getInputInfo();
    if (inputs.length != expectedInputs.length) {
      throw const OnnxModelException('The ONNX input count is unexpected.');
    }
    for (final input in inputs) {
      final name = input['name'];
      final type = input['type']?.toString().toLowerCase() ?? '';
      final shape = input['shape'];
      if (name is! String ||
          !expectedInputs.contains(name) ||
          !type.contains('float') ||
          !_isSingleFeatureShape(shape)) {
        throw const OnnxModelException(
          'An ONNX input type or shape does not match the expected float feature contract.',
        );
      }
    }

    final outputs = await session.getOutputInfo();
    final label = outputs.where((item) => item['name'] == _labelOutputName);
    final probabilities = outputs.where(
      (item) => item['name'] == _probabilityOutputName,
    );
    if (outputs.length != 2 || label.length != 1 || probabilities.length != 1) {
      throw const OnnxModelException('The ONNX output metadata is unexpected.');
    }
    if (!(label.single['type']?.toString().toLowerCase().contains('string') ??
            false) ||
        !_isBatchShape(label.single['shape']) ||
        !(probabilities.single['type']?.toString().toLowerCase().contains(
              'float',
            ) ??
            false) ||
        !_isClassProbabilityShape(probabilities.single['shape'])) {
      throw const OnnxModelException(
        'The ONNX output types or shapes do not match the expected label/probability contract.',
      );
    }
  }

  bool _isSingleFeatureShape(Object? value) {
    if (value is! List || value.length != 2 || value[1] is! num) return false;
    final batch = value[0];
    return value[1] == 1 &&
        (batch == null ||
            batch is String ||
            (batch is num && (batch < 0 || batch == 1)));
  }

  bool _isBatchShape(Object? value) {
    if (value is! List || value.length != 1) return false;
    final batch = value.single;
    return batch == null ||
        batch is String ||
        (batch is num && (batch < 0 || batch == 1));
  }

  bool _isClassProbabilityShape(Object? value) {
    if (value is! List || value.length != 2 || value[1] is! num) return false;
    return value[1] == ModelMetadata.expectedClassOrder.length &&
        _isBatchShape([value[0]]);
  }

  Future<OnnxModelOutput> run(Map<String, double> features) async {
    if (_closed) {
      throw const OnnxModelException('The on-device model session is closed.');
    }
    if (_activeRun != null) {
      throw const OnnxModelException(
        'A prediction is already running. Wait for it to finish and retry.',
      );
    }
    final active = Completer<void>();
    _activeRun = active;
    final tensors = <OrtValue>[];
    Map<String, OrtValue>? outputs;
    try {
      final model = await metadata;
      if (features.keys.toSet().length !=
              model.selectedNumericFeatures.length ||
          model.selectedNumericFeatures.any(
            (name) => !features.containsKey(name),
          )) {
        throw const OnnxModelException(
          'Assessment inputs do not match the model feature contract.',
        );
      }
      final inputs = <String, OrtValue>{};
      for (final feature in model.selectedNumericFeatures) {
        final value = features[feature]!;
        if (value.isInfinite || (value.isNaN && !_allowsNaN(feature))) {
          throw const OnnxModelException(
            'An assessment value is missing or invalid for this model.',
          );
        }
        final tensor = await OrtValue.fromList(
          Float32List.fromList([value]),
          const [1, 1],
        );
        tensors.add(tensor);
        inputs[feature] = tensor;
      }
      final session = await _session();
      if (_closed) {
        throw const OnnxModelException(
          'The on-device model session was closed.',
        );
      }
      outputs = await session.run(inputs);
      final labelTensor = outputs[_labelOutputName];
      final probabilityTensor = outputs[_probabilityOutputName];
      if (labelTensor == null ||
          labelTensor.dataType != OrtDataType.string ||
          labelTensor.shape.length != 1 ||
          labelTensor.shape.single != 1 ||
          probabilityTensor == null ||
          probabilityTensor.dataType != OrtDataType.float32 ||
          probabilityTensor.shape.length != 2 ||
          probabilityTensor.shape[0] != 1 ||
          probabilityTensor.shape[1] !=
              ModelMetadata.expectedClassOrder.length) {
        throw const OnnxModelException(
          'The model returned an unexpected prediction format.',
        );
      }
      final labels = await labelTensor.asFlattenedList();
      final rawProbabilities = await probabilityTensor.asFlattenedList();
      if (labels.length != 1 ||
          labels.single is! String ||
          rawProbabilities.length != ModelMetadata.expectedClassOrder.length ||
          rawProbabilities.any((value) => value is! num)) {
        throw const OnnxModelException(
          'The model did not return one label and three class probabilities.',
        );
      }
      return OnnxModelOutput(
        label: labels.single as String,
        probabilities: rawProbabilities
            .cast<num>()
            .map((value) => value.toDouble())
            .toList(growable: false),
      );
    } on OnnxModelException {
      rethrow;
    } catch (_) {
      throw const OnnxModelException(
        'On-device inference failed. Your answers are still available; retry when ready.',
      );
    } finally {
      for (final output in outputs?.values ?? const <OrtValue>[]) {
        try {
          await output.dispose();
        } catch (_) {
          // Continue releasing the remaining native values.
        }
      }
      for (final tensor in tensors) {
        try {
          await tensor.dispose();
        } catch (_) {
          // Continue releasing the remaining native values.
        }
      }
      if (identical(_activeRun, active)) _activeRun = null;
      if (!active.isCompleted) active.complete();
    }
  }

  /// Loads and validates the shared session before a batch begins.
  Future<void> prepare() async {
    await metadata;
    await _session();
  }

  bool _allowsNaN(String feature) =>
      feature == 'resting_heart_rate' ||
      feature == 'weekly_exercise_min' ||
      feature == 'deadlines_per_unit';

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _activeRun?.future;
    final pending = _sessionFuture;
    if (pending != null) {
      try {
        await (await pending).close();
      } catch (_) {
        // An initialization failure has no live native session to dispose.
      }
    }
  }
}
