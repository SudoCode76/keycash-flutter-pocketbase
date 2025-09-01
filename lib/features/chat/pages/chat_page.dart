import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/message_bubble.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send(ChatProvider provider) async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    await provider.sendMessage(text);
    await Future.delayed(const Duration(milliseconds: 100));
    if (mounted) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        appBar: AppBar(
          title: const Text('Asesor financiero (Chat)'),
          centerTitle: false,
          automaticallyImplyLeading: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Mensajes
              Expanded(
                child: Consumer<ChatProvider>(
                  builder: (context, provider, child) {
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(AppConstants.spacing),
                      itemCount: provider.messages.length + 1,
                      itemBuilder: (context, index) {
                        if (index < provider.messages.length) {
                          final msg = provider.messages[index];
                          return MessageBubble(message: msg);
                        }
                        if (provider.isLoading) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: 8),
                                Text('Escribiendo...'),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    );
                  },
                ),
              ),

              // Error
              Consumer<ChatProvider>(
                builder: (context, provider, child) {
                  if (provider.error == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacing,
                      vertical: AppConstants.spacingSmall,
                    ),
                    child: Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingSmall),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                provider.error!,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onErrorContainer,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onErrorContainer),
                              onPressed: () => provider.clearError(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Input
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacing,
                  0,
                  AppConstants.spacing,
                  AppConstants.spacing,
                ),
                child: Consumer<ChatProvider>(
                  builder: (context, provider, child) {
                    return Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(provider),
                            decoration: const InputDecoration(
                              hintText: 'Escribe tu consulta financiera...',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingSmall),
                        IconButton.filled(
                          onPressed: provider.isLoading
                              ? null
                              : () => _send(provider),
                          icon: const Icon(Icons.send),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}