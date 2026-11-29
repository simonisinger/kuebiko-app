/// Font used for text inside <code> elements.
///
/// 'monospace' is resolved by Android and Linux (fontconfig). The fallbacks
/// cover iOS/macOS (Menlo, Courier) and Windows (Consolas, Courier New).
const String codeFontFamily = 'monospace';
const List<String> codeFontFamilyFallback = ['Menlo', 'Consolas', 'Courier New', 'Courier'];
