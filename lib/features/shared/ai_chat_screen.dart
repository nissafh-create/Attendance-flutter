import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/ai_provider.dart';
import '../../providers/auth_provider.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submitQuestion(AiProvider aiProv, String text) {
    final authProv = context.read<AuthProvider>();
    final user = authProv.currentUser;
    if (user == null || text.trim().isEmpty) return;

    _controller.clear();
    aiProv.sendMessage(user: user, question: text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();
    final aiProv = context.watch<AiProvider>();
    final user = authProv.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text(AppStrings.noDataFound)),
      );
    }

    final suggested = aiProv.getSuggestedQuestions(user.role);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.getSeedForRole(user.role).withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_awesome_rounded, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.aiAssistantTitle, style: TextStyle(fontSize: 16)),
                Text(
                  AppStrings.aiReadOnlyNotice,
                  style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (aiProv.messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: AppStrings.aiClearHistory,
              onPressed: () => aiProv.clearConversation(),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Error banner if any
            if (aiProv.errorMessage != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.statusAbsentBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.statusAbsentText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        aiProv.errorMessage!,
                        style: const TextStyle(
                          color: AppTheme.statusAbsentText,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Messages List / Welcome Empty State
            Expanded(
              child: aiProv.messages.isEmpty
                  ? _buildEmptyState(aiProv, suggested)
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: aiProv.messages.length + (aiProv.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == aiProv.messages.length && aiProv.isLoading) {
                          return _buildLoadingBubble(user.role);
                        }
                        final msg = aiProv.messages[index];
                        return _buildChatBubble(msg, user.role);
                      },
                    ),
            ),

            // Bottom Suggested questions chips if messages present
            if (aiProv.messages.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: suggested.map((q) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 12)),
                        onPressed: aiProv.isLoading ? null : () => _submitQuestion(aiProv, q),
                        backgroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E4E9)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

            // Bottom Input bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFECEEF2))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: AppStrings.aiInputHint,
                        hintStyle: const TextStyle(fontSize: 14, color: AppTheme.textMuted),
                        filled: true,
                        fillColor: AppTheme.background,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (text) => _submitQuestion(aiProv, text),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.getSeedForRole(user.role),
                      foregroundColor: AppTheme.textCharcoal,
                    ),
                    icon: const Icon(Icons.send_rounded),
                    onPressed: aiProv.isLoading
                        ? null
                        : () => _submitQuestion(aiProv, _controller.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(AiProvider aiProv, List<String> suggested) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 550),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 48,
                  color: Color(0xFF7A6FCD),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                AppStrings.aiEmptyPrompt,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textCharcoal,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(width: 10, height: 8),
              const Text(
                'Posez des questions sur vos présences, séances ou statistiques autorisées.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.aiSuggestedTitle,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
              ...suggested.map((q) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(color: Color(0xFFE2E4E9)),
                      ),
                      icon: const Icon(Icons.help_outline_rounded, size: 18),
                      label: Text(
                        q,
                        style: const TextStyle(
                          color: AppTheme.textCharcoal,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () => _submitQuestion(aiProv, q),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage msg, UserRole role) {
    final isUser = msg.isUser;
    final seed = AppTheme.getSeedForRole(role);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 600),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? seed.withOpacity(0.55) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: Border.all(
            color: isUser ? Colors.transparent : const BorderSide(color: Color(0xFFECEEF2)).color,
          ),
        ),
        child: SelectableText(
          msg.text,
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: AppTheme.textCharcoal,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingBubble(UserRole role) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECEEF2)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text(
              AppStrings.aiThinking,
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
