# Project instructions

## Development workflow

- Prioritize source-code development. For authorized coding requests, edit the project files directly rather than only describing implementation.
- Create, modify, refactor, and organize related files as needed. Fix related imports, references, dependencies, and implementation errors as part of the authorized task. Do not impose file modification limits unless the request explicitly requires them.
- Make routine development decisions without unnecessary confirmation. Preserve existing working functionality.
- Do not require `flutter devices`, `flutter run`, emulator testing, or physical-device testing to continue development. The project owner handles application testing on a physical Android phone.
- Automated tests are useful when appropriate, but are not a mandatory prerequisite for continuing development. When the project owner reports an error, investigate and help resolve it.
- Keep development reports concise. Defer extensive Markdown documentation work until final submission preparation, while keeping AI-use and genuine contribution records accurate during development.

## Architecture and design

- Keep `lib/main.dart` initialization-only: the entry point, required initialization calls, and `runApp`. Put the root widget, `MaterialApp`, routes, and application-level configuration in `lib/app.dart`.
- Maintain modular Flutter architecture. Separate screens, reusable widgets, themes, constants, navigation, services, and business logic where useful; avoid unnecessary files and dependencies.
- Centralize colors and application styling. Use Material 3 and preserve StressLens's calm, accessible student-wellness identity relevant to the Student Stress Level dataset.
- Use built-in Flutter icons for initial branding. Keep text readable; future stress results must include labels and must not rely on color alone.
- Preserve existing functionality and configuration unrelated to the requested task.

## Academic use and phase boundaries

- Prioritize practical development and concrete source-code assistance within the instructor's authorized AI-use scope.
- Provide implementation examples, source-code assistance, debugging, refactoring, and technical explanations as permitted.
- The project owner is responsible for understanding the implementation and personally testing the application.
- Accurately record AI-generated code and genuine member contributions.
- Defer comprehensive documentation until final submission preparation.
- Complete the currently requested development tasks before advancing to the next phase.
- Introduce Firebase, databases, machine learning integration, and other dependencies when required by the current development phase.
- Protect credentials and private user data.

## Git

- The project owner handles Git operations. Never execute `git init`, `git add`, `git commit`, or `git push`.
- Read-only Git inspection is permitted. Do not execute `git pull` or merge operations without explicit authorization, and do not create or modify GitHub repositories. Suggest commit messages when requested; the project owner executes Git commands.
- The first GitHub push is planned after functional authentication and the initial dashboard are implemented.
