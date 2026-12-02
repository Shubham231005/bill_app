import '../models/template.dart';

class FormulaEngine {
  static Map<String, dynamic> computeRow(
    List<TemplateColumn> columns,
    Map<String, dynamic> inputValues,
  ) {
    final values = Map<String, dynamic>.from(inputValues);

    for (final col in columns) {
      if (col.isFormula) {
        values[col.id] = _evaluate(col.formula!, values);
      }
    }
    return values;
  }

  static double computeTotal(
    List<TemplateColumn> columns,
    List<Map<String, dynamic>> rows,
  ) {
    final totalCol = columns.where((c) => c.id == 'total' || c.id == 'amount').toList();
    if (totalCol.isEmpty) return 0;
    final colId = totalCol.first.id;

    double sum = 0;
    for (final row in rows) {
      final v = row[colId];
      if (v is num) sum += v;
    }
    return sum;
  }

  static double _evaluate(String formula, Map<String, dynamic> values) {
    final tokens = _tokenize(formula);
    return _parseExpression(tokens, 0, values).$1;
  }

  static List<String> _tokenize(String formula) {
    final tokens = <String>[];
    final buf = StringBuffer();

    for (int i = 0; i < formula.length; i++) {
      final c = formula[i];
      if (c == '+' || c == '-' || c == '*' || c == '/' || c == '(' || c == ')') {
        if (buf.isNotEmpty) {
          tokens.add(buf.toString());
          buf.clear();
        }
        tokens.add(c);
      } else if (c != ' ') {
        buf.write(c);
      }
    }
    if (buf.isNotEmpty) tokens.add(buf.toString());
    return tokens;
  }

  static (double, int) _parseExpression(
      List<String> tokens, int pos, Map<String, dynamic> values) {
    var (left, nextPos) = _parseTerm(tokens, pos, values);

    while (nextPos < tokens.length &&
        (tokens[nextPos] == '+' || tokens[nextPos] == '-')) {
      final op = tokens[nextPos];
      final (right, np) = _parseTerm(tokens, nextPos + 1, values);
      nextPos = np;
      left = op == '+' ? left + right : left - right;
    }
    return (left, nextPos);
  }

  static (double, int) _parseTerm(
      List<String> tokens, int pos, Map<String, dynamic> values) {
    var (left, nextPos) = _parseFactor(tokens, pos, values);

    while (nextPos < tokens.length &&
        (tokens[nextPos] == '*' || tokens[nextPos] == '/')) {
      final op = tokens[nextPos];
      final (right, np) = _parseFactor(tokens, nextPos + 1, values);
      nextPos = np;
      left = op == '*' ? left * right : (right != 0 ? left / right : 0);
    }
    return (left, nextPos);
  }

  static (double, int) _parseFactor(
      List<String> tokens, int pos, Map<String, dynamic> values) {
    if (pos >= tokens.length) return (0, pos);

    if (tokens[pos] == '(') {
      final (val, np) = _parseExpression(tokens, pos + 1, values);
      final closePos = np < tokens.length && tokens[np] == ')' ? np + 1 : np;
      return (val, closePos);
    }

    final token = tokens[pos];
    final num? number = num.tryParse(token);
    if (number != null) return (number.toDouble(), pos + 1);

    final v = values[token];
    if (v is num) return (v.toDouble(), pos + 1);
    return (0, pos + 1);
  }
}
