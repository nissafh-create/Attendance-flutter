import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/user_model.dart';
import '../services/ai_service.dart';

class ChatMessage {
  final String role; // 'user' or 'assistant'
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.text,
    required this.timestamp,
  });

  bool get isUser => role == 'user';
}

class AiProvider extends ChangeNotifier {
  final AiService _aiService = AiService();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _lastUserId;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Clears chat history automatically on logout or user switch.
  void syncUser(String? uid) {
    if (_lastUserId != uid) {
      _lastUserId = uid;
      _messages.clear();
      _errorMessage = null;
      _isLoading = false;
    }
  }

  List<String> getSuggestedQuestions(UserRole role) {
    switch (role) {
      case UserRole.student:
        return [
          'Combien d\'absences injustifiées ai-je ?',
          'Quel est mon taux de présence global ?',
          'Quelles sont mes réclamations en attente ?',
        ];
      case UserRole.teacher:
        return [
          'Quels élèves ont le plus d\'absences dans mes cours ?',
          'Ai-je des déclarations d\'élèves à valider ?',
          'Quelles sont les réclamations ouvertes pour mes cours ?',
        ];
      case UserRole.director:
        return [
          'Quelle classe a le taux d\'absence le plus élevé ?',
          'Combien de réclamations escaladées attendent une décision ?',
          'Quels élèves ont dépassé le seuil limite d\'absences ?',
        ];
    }
  }

  Future<void> sendMessage({
    required UserModel user,
    required String question,
  }) async {
    final query = question.trim();
    if (query.isEmpty || _isLoading) return;

    _errorMessage = null;
    _messages.add(ChatMessage(
      role: 'user',
      text: query,
      timestamp: DateTime.now(),
    ));
    _isLoading = true;
    notifyListeners();

    try {
      // Build history for API
      final history = _messages
          .map((m) => {'role': m.role, 'content': m.text})
          .toList();

      final answer = await _aiService.askQuestion(
        user: user,
        question: query,
        chatHistory: history,
      );

      _messages.add(ChatMessage(
        role: 'assistant',
        text: answer,
        timestamp: DateTime.now(),
      ));
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearConversation() {
    _messages.clear();
    _errorMessage = null;
    notifyListeners();
  }
}
