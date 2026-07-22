/// Rough token estimate — good enough for a pre-send budget check, not
/// meant to match Groq's tokenizer exactly. ~4 characters per token is a
/// standard rule of thumb for English text.
int estimateTokens(String text) => (text.length / 4).ceil();

/// Splits [text] into chunks of at most [chunkSize] characters, trying to
/// break on a paragraph/sentence boundary near the limit instead of
/// mid-word wherever reasonably possible.
List<String> chunkText(String text, {int chunkSize = 3500}) {
  if (text.length <= chunkSize) return [text];

  final chunks = <String>[];
  var start = 0;
  while (start < text.length) {
    var end = (start + chunkSize).clamp(0, text.length);
    if (end < text.length) {
      // Prefer breaking at the last paragraph/sentence break within the
      // chunk so we don't cut a sentence in half.
      final slice = text.substring(start, end);
      final lastBreak = slice.lastIndexOf('\n\n');
      final lastSentence = slice.lastIndexOf('. ');
      final breakPoint = lastBreak > chunkSize * 0.6
          ? lastBreak + 2
          : (lastSentence > chunkSize * 0.6 ? lastSentence + 2 : -1);
      if (breakPoint > 0) end = start + breakPoint;
    }
    chunks.add(text.substring(start, end).trim());
    start = end;
  }
  return chunks;
}
