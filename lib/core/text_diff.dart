enum DiffOp { same, added, removed }

class DiffLine {
  const DiffLine(this.op, this.text);
  final DiffOp op;
  final String text;

  @override
  String toString() =>
      '${op == DiffOp.added
          ? '+'
          : op == DiffOp.removed
          ? '-'
          : ' '}$text';
}

/// Minimal line based diff using the longest common subsequence.
class TextDiff {
  TextDiff._();

  /// Inputs larger than this many lines on either side fall back to a
  /// simple "everything changed" diff to keep the UI responsive.
  static const maxLines = 3000;

  static List<DiffLine> lines(String before, String after) {
    final a = before.split('\n');
    final b = after.split('\n');

    // Trim common prefix and suffix; payload updates are usually small.
    var start = 0;
    while (start < a.length && start < b.length && a[start] == b[start]) {
      start++;
    }
    var endA = a.length, endB = b.length;
    while (endA > start && endB > start && a[endA - 1] == b[endB - 1]) {
      endA--;
      endB--;
    }

    final out = <DiffLine>[
      for (var i = 0; i < start; i++) DiffLine(DiffOp.same, a[i]),
    ];
    final ma = a.sublist(start, endA);
    final mb = b.sublist(start, endB);

    if (ma.length > maxLines || mb.length > maxLines) {
      out.addAll(ma.map((l) => DiffLine(DiffOp.removed, l)));
      out.addAll(mb.map((l) => DiffLine(DiffOp.added, l)));
    } else {
      out.addAll(_lcs(ma, mb));
    }
    for (var i = endA; i < a.length; i++) {
      out.add(DiffLine(DiffOp.same, a[i]));
    }
    return out;
  }

  static List<DiffLine> _lcs(List<String> a, List<String> b) {
    final n = a.length, m = b.length;
    // dp[i][j] = LCS length of a[i..] and b[j..]
    final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        dp[i][j] = a[i] == b[j]
            ? dp[i + 1][j + 1] + 1
            : (dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
      }
    }
    final out = <DiffLine>[];
    var i = 0, j = 0;
    while (i < n && j < m) {
      if (a[i] == b[j]) {
        out.add(DiffLine(DiffOp.same, a[i]));
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        out.add(DiffLine(DiffOp.removed, a[i++]));
      } else {
        out.add(DiffLine(DiffOp.added, b[j++]));
      }
    }
    while (i < n) {
      out.add(DiffLine(DiffOp.removed, a[i++]));
    }
    while (j < m) {
      out.add(DiffLine(DiffOp.added, b[j++]));
    }
    return out;
  }
}
