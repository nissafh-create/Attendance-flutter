import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../core/constants/app_strings.dart';
import '../models/user_model.dart';
import 'ai_context_builder.dart';
import 'audit_service.dart';

class AiService {
  /// The Groq model in one single constant as specified
  static const String groqModel = 'qwen/qwen3.8-27b';
  static const List<String> fallbackModels = [
    'qwen/qwen3.8-27b',
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
  ];
  static const String _groqEndpoint = 'https://api.groq.com/openai/v1/chat/completions';
  static const double _temperature = 0.2;

  final AiContextBuilder _contextBuilder = AiContextBuilder();
  final AuditService _auditService = AuditService();

  /// Sends a question to Groq LLM with role-scoped context
  Future<String> askQuestion({
    required UserModel user,
    required String question,
    required List<Map<String, String>> chatHistory, // [{'role': 'user'|'assistant', 'content': '...'}]
  }) async {
    final apiKey = dotenv.env['GROQ_API_KEY'] ?? '';

    if (apiKey.isEmpty || apiKey == 'your_groq_api_key_here') {
      throw Exception(AppStrings.aiErrorApiKey);
    }

    // 1. Log query to audit trail
    try {
      await _auditService.logAction(
        actorId: user.uid,
        actorName: user.fullName,
        actorRole: user.role.keyName,
        action: 'ai_query',
        targetType: 'ai_assistant',
        targetId: user.uid,
        newValue: {'question': question},
      );
    } catch (_) {
      // Non-blocking if audit fails
    }

    // 2. Build role-scoped context summary
    final contextJson = await _contextBuilder.buildContextForUser(user);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // 3. System prompt enforcing read-only, French, factual grounding
    final systemPrompt = '''
Tu es l'assistant IA officiel de la plateforme de gestion des absences scolaires.
Tu t'adresses à : ${user.fullName} (Rôle : ${user.role.labelFr}).
Date du jour : $todayStr.

RÈGLES STRICTES :
1. Tu es en LECTURE SEULE. Tu ne peux rien modifier, créer ou supprimer.
2. Réponds dans la langue de la question (français par défaut, ou anglais si la question est posée en anglais), avec des phrases claires, courtes et polies. Tu peux utiliser des listes à puces ou des chiffres précis si nécessaire.
3. Tu dois utiliser STRICTEMENT les données fournies ci-dessous dans le résumé JSON. Si une information n'est pas dans les données fournies, réponds honnêtement que cette information ne figure pas dans les données disponibles, sans rien inventer.
4. Tu dois refuser catégoriquement de divulguer des données concernant d'autres élèves si l'utilisateur est un élève.
5. Sois direct et concis.

DONNÉES DISPONIBLES POUR CET UTILISATEUR :
$contextJson
''';

    // 4. Build messages payload
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      // Include last few messages for conversational context
      ...chatHistory.take(6),
      {'role': 'user', 'content': question},
    ];

    Exception? lastException;

    for (final model in fallbackModels) {
      try {
        final response = await http
            .post(
              Uri.parse(_groqEndpoint),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $apiKey',
              },
              body: jsonEncode({
                'model': model,
                'temperature': _temperature,
                'messages': messages,
                'max_tokens': 800,
              }),
            )
            .timeout(const Duration(seconds: 25));

        if (response.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          final content = decoded['choices']?[0]?['message']?['content'] as String?;
          return content?.trim() ?? 'Désolé, aucune réponse générée.';
        } else if (response.statusCode == 404 ||
            (response.statusCode == 400 && response.body.contains('decommissioned'))) {
          // Model deprecated/not found; fallback to next
          continue;
        } else if (response.statusCode == 401) {
          throw Exception(AppStrings.aiErrorApiKey);
        } else if (response.statusCode == 429) {
          throw Exception(AppStrings.aiErrorRateLimit);
        } else {
          throw Exception('Erreur Groq (${response.statusCode}) : ${response.body}');
        }
      } on SocketException {
        throw Exception(AppStrings.aiErrorNetwork);
      } on TimeoutException {
        throw Exception(AppStrings.aiErrorTimeout);
      } catch (e) {
        if (e.toString().contains('Failed to fetch') || e.toString().contains('XMLHttpRequest')) {
          throw Exception(
            'Erreur d\'accès réseau/CORS navigateur. Pour tester sur Web, lancez Chrome avec les drapeaux CORS ou utilisez l\'émulateur Android. En production, un proxy Firebase Cloud Function est recommandé.',
          );
        }
        lastException = e is Exception ? e : Exception(e.toString());
      }
    }

    if (lastException != null) throw lastException;
    throw Exception('Aucun modèle IA disponible actuellement.');
  }
}
