import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/search_result.dart';

/// Wraps the Tavily Search API (https://tavily.com) — built specifically
/// for grounding LLM answers, so it returns clean snippets rather than
/// raw HTML search-results pages.
///
/// Reads the key from --dart-define=TAVILY_API_KEY. Get a free key
/// (1,000 searches/month on the free tier as of writing) at
/// https://app.tavily.com
class SearchService {
  SearchService._();
  static final SearchService instance = SearchService._();

  static const String _apiKey =
      String.fromEnvironment('TAVILY_API_KEY', defaultValue: '');
  static const String _endpoint = 'https://api.tavily.com/search';

  bool get isConfigured => _apiKey.isNotEmpty;

  /// Returns up to [maxResults] web results for [query].
  /// Returns an empty list (never throws) on any failure — a failed
  /// search should degrade to a normal, ungrounded chat answer rather
  /// than break the conversation.
  Future<List<SearchResult>> search(String query, {int maxResults = 5}) async {
    if (!isConfigured || query.trim().isEmpty) return [];
    try {
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'api_key': _apiKey,
              'query': query,
              'search_depth': 'basic',
              'max_results': maxResults,
              'include_answer': false,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) return [];

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final results = data['results'] as List?;
      if (results == null) return [];

      return results
          .map((r) => SearchResult(
                title: (r['title'] as String?)?.trim() ?? '',
                url: (r['url'] as String?)?.trim() ?? '',
                snippet: (r['content'] as String?)?.trim() ?? '',
              ))
          .where((r) => r.url.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
