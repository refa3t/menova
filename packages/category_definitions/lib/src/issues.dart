/// One reason a definition, product, ingredient, offer or file is invalid
/// (FR-CD-04).
class DefinitionIssue {
  const DefinitionIssue(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => '$path: $message';
}

/// The issues one validation finds, in the order it finds them.
class IssueLog {
  final List<DefinitionIssue> _issues = [];

  /// What was found so far (a copy the caller owns).
  List<DefinitionIssue> get issues => List.of(_issues);

  void add(String path, String message) =>
      _issues.add(DefinitionIssue(path, message));

  /// Every translated name in [names] (`<prefix>names.<lang>`) must have
  /// text.
  void requireNames(Map<String, String> names, {String prefix = ''}) {
    for (final e in names.entries) {
      if (e.value.trim().isEmpty) {
        add('${prefix}names.${e.key}', 'must not be empty');
      }
    }
  }

  /// [name] (`<prefix>name`) and its translations must have text.
  void requireName(
    String name,
    Map<String, String> names, {
    String prefix = '',
  }) {
    if (name.trim().isEmpty) add('${prefix}name', 'must not be empty');
    requireNames(names, prefix: prefix);
  }
}
