
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:moneymind_ai/features/ai/ai_coach_api.dart';

const _background = Color(0xFF101411);
const _surface = Color(0xFF1A201B);
const _accent = Color(0xFF9BE564);
const _muted = Color(0xFF9AA69B);

final aiAnalysisProvider = FutureProvider<String>((ref) async {
  return ref.watch(aiCoachApiProvider).getAnalysis();
});

class AiCoachScreen extends ConsumerWidget {
  const AiCoachScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = ref.watch(aiAnalysisProvider);

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        title: const Text(
          'AI Money Coach',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh analysis',
            onPressed: () => ref.invalidate(aiAnalysisProvider),
            icon: const Icon(Icons.refresh_rounded, color: _accent),
          ),
        ],
      ),
      body: SafeArea(
        child: analysis.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: _accent),
          ),
          error: (error, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: Colors.redAccent,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load your analysis',
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check that your FastAPI backend is running.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(aiAnalysisProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (text) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _accent.withValues(alpha: 0.2),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: _accent,
                      size: 32,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your financial insights',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Powered by Google Gemini',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: MarkdownBody(
                  data: text,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet(
                    p: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.7,
                    ),
                    h3: const TextStyle(
                      color: _accent,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                    h2: const TextStyle(
                      color: _accent,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                    strong: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    listBullet: const TextStyle(color: _accent),
                    em: const TextStyle(color: _muted),
                    horizontalRuleDecoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Colors.white12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AiChatScreenPlaceholder(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('Chat with your Money Coach'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: _background,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AiChatScreenPlaceholder extends StatelessWidget {
  const AiChatScreenPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('AI Money Coach Chat'),
        backgroundColor: _background,
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text(
          'Chat interface is our next step!',
          style: TextStyle(color: _muted),
        ),
      ),
    );
  }
}
