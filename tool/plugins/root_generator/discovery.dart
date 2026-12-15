part of 'generate.dart';

final bases = <String, ClassDeclaration>{};
final models = <String, ClassDeclaration>{};
final paths = <String, String>{};

Map<String, ClassDeclaration> discover() {
  final classes = <String, ClassDeclaration>{};
  final files =
      lib
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.uri.path.compareTo(b.uri.path));
  for (final file in files) {
    final text = file.readAsStringSync();
    if (!text.contains('root_contract.dart')) continue;
    final path = file.uri.path
        .substring(lib.uri.path.length)
        .replaceFirst(RegExp(r'\.dart$'), '');
    final unit = parseString(content: text, path: file.path).unit;
    if (!unit.directives.whereType<ImportDirective>().any((i) {
      final uri = i.uri.stringValue;
      return uri != null &&
          i.prefix == null &&
          file.uri.resolve(uri) == lib.uri.resolve('core/root_contract.dart');
    }))
      continue;
    for (final e in unit.declarations.whereType<EnumDeclaration>()) {
      if (e.name.lexeme.startsWith('_')) continue;
      enums.add(e.name.lexeme);
      enumTypes[e.name.lexeme] = e.constants
          .map((c) => "'" + c.name.lexeme + "'")
          .join('|');
    }
    for (final node in unit.declarations.whereType<ClassDeclaration>()) {
      final marks = node.metadata
          .map((a) => a.name.toSource())
          .where(const {'rootModule', 'rootBase', 'rootModel'}.contains);
      if (marks.isEmpty) continue;
      final name = node.name.lexeme;
      if (paths.containsKey(name))
        throw StateError('Ambiguous Root class: $name');
      paths[name] = path;
      if (marks.single == 'rootBase') {
        bases[name] = node;
        continue;
      }
      if (name.startsWith('_') || node.typeParameters != null)
        throw StateError('Expected concrete public Root class: $name');
      if (marks.single == 'rootModel') {
        models[name] = node;
      } else {
        classes[name] = node;
      }
    }
  }
  if (classes.isEmpty) throw StateError('No Root modules found');
  return classes;
}

// Substitute type nodes only, never identifiers in parameter names, default
// values or string literals. Reparse the specialized declaration for codegen.
class _Types extends RecursiveAstVisitor<void> {
  _Types(this.arguments);
  final Map<String, String> arguments;
  final changes = <NamedType, String>{};
  @override
  void visitNamedType(NamedType node) {
    final replacement = arguments[node.name2.lexeme];
    if (replacement != null && node.importPrefix == null) {
      changes[node] =
          replacement +
          (node.question != null && !replacement.endsWith('?') ? '?' : '');
    } else {
      super.visitNamedType(node);
    }
  }
}

ClassDeclaration specialize(ClassDeclaration base, NamedType type) {
  final vars = base.typeParameters?.typeParameters ?? [];
  final args = type.typeArguments?.arguments ?? [];
  if (vars.length != args.length)
    throw StateError('Root base requires concrete type arguments: $type');
  if (vars.isEmpty) return base;
  final visitor = _Types({
    for (var i = 0; i < vars.length; i++)
      vars[i].name.lexeme: args[i].toSource(),
  });
  base.extendsClause?.accept(visitor);
  for (final m in base.members) {
    if (m is FieldDeclaration) m.fields.type?.accept(visitor);
    if (m is MethodDeclaration && m.typeParameters == null) {
      m.returnType?.accept(visitor);
      m.parameters?.accept(visitor);
    }
  }
  var src = File.fromUri(lib.uri.resolve(paths[base.name.lexeme]! + '.dart'))
      .readAsStringSync();
  src = src.substring(base.offset, base.end);
  final edits = visitor.changes.entries.toList()
    ..sort((a, b) => b.key.offset.compareTo(a.key.offset));
  for (final edit in edits) {
    src = src.replaceRange(
      edit.key.offset - base.offset,
      edit.key.end - base.offset,
      edit.value,
    );
  }
  return parseString(content: src).unit.declarations
      .whereType<ClassDeclaration>()
      .single;
}

Iterable<ClassDeclaration> lineage(ClassDeclaration cls) sync* {
  final seen = <String>{};
  while (true) {
    if (!seen.add(cls.name.lexeme)) throw StateError('Cyclic Root inheritance');
    yield cls;
    final parent = cls.extendsClause?.superclass;
    if (parent == null || parent.importPrefix != null) return;
    final base = bases[parent.name2.lexeme];
    if (base == null) return;
    cls = specialize(base, parent);
  }
}

// Most derived declaration wins, even if its signature is unsupported.
Iterable<AstNode> surface(List<ClassDeclaration> hierarchy) sync* {
  final seen = <String>{};
  for (final cls in hierarchy) {
    for (final member in cls.members) {
      if (member is MethodDeclaration &&
          !member.isStatic &&
          !member.isSetter &&
          seen.add(member.name.lexeme) &&
          !member.isAbstract)
        yield member;
      if (member is FieldDeclaration && !member.isStatic) {
        for (final f in member.fields.variables) {
          if (seen.add(f.name.lexeme)) yield f;
        }
      }
    }
  }
}
