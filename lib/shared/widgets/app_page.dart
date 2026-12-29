import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

// 在宽屏上让导航、操作按钮与正文始终处于同一栏。
class AppPage extends StatelessWidget {
  final PreferredSizeWidget appBar;
  final Widget body;
  final List<Widget> notices;
  final double maxWidth;

  const AppPage({
    super.key,
    required this.appBar,
    required this.body,
    this.notices = const [],
    this.maxWidth = 800,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Scaffold(
            appBar: appBar,
            body: SafeArea(
              top: false,
              child: notices.isEmpty
                  ? body
                  : LayoutBuilder(
                      builder: (context, constraints) => Column(
                        children: [
                          // 键盘弹出或横屏时也为列表保留空间，长提示可单独滚动。
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * .4,
                            ),
                            child: SingleChildScrollView(
                              primary: false,
                              child: Column(children: notices),
                            ),
                          ),
                          Expanded(child: body),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class PageHint extends StatelessWidget {
  const PageHint({
    super.key,
    this.icon,
    this.illustration,
    this.title,
    required this.message,
    this.action,
  }) : assert(icon != null || illustration != null);

  final IconData? icon;
  final Widget? illustration;
  final String? title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              illustration ??
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: colors.primaryContainer,
                    child: Icon(icon, size: 32, color: colors.primary),
                  ),
              const SizedBox(height: AppSpacing.md),
              if (title != null) ...[
                Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
