import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/apple_ui.dart';

class TypingChallengeModal extends StatefulWidget {
  final String phrase;
  final Future<void> Function(int attempts) onSolved;

  const TypingChallengeModal({
    super.key,
    required this.phrase,
    required this.onSolved,
  });

  @override
  State<TypingChallengeModal> createState() => _TypingChallengeModalState();
}

class _TypingChallengeModalState extends State<TypingChallengeModal> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ShakeController _shakeController = ShakeController();

  int _attempts = 0;
  String? _errorText;
  bool _submitting = false;

  bool get _isExactMatch =>
      _controller.text.trim().toLowerCase() ==
      widget.phrase.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _errorText = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_isExactMatch) {
      setState(() {
        _attempts++;
        _errorText = 'Not quite — type the exact wake-up phrase.';
        _controller.clear();
      });
      HapticFeedback.heavyImpact();
      _shakeController.shake();
      _focusNode.requestFocus();
      return;
    }

    setState(() => _submitting = true);
    HapticFeedback.mediumImpact();
    await widget.onSolved(_attempts + 1);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      canPop: false,
      child: Material(
        type: MaterialType.transparency,
        child: DefaultTextStyle(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            decoration: TextDecoration.none,
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 14),
              child: Center(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 410),
                    child: ShakeWidget(
                      controller: _shakeController,
                      child: GlassCard(
                        blur: 18,
                        tintColor: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
                        borderColor: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(28),
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.activeOrange
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    CupertinoIcons.keyboard,
                                    color: AppColors.activeOrange,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Type to Stop Alarm',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Enter the fading phrase below exactly',
                                        style: TextStyle(
                                          color: Color(0xFFB0B0B8),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_attempts > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.appleRed
                                          .withValues(alpha: 0.24),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '$_attempts ${_attempts == 1 ? 'try' : 'tries'}',
                                      style: const TextStyle(
                                        color: AppColors.appleRed,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _isExactMatch
                                      ? AppColors.appleGreen
                                      : (_errorText != null
                                          ? AppColors.appleRed
                                          : Colors.white
                                              .withValues(alpha: 0.16)),
                                  width: 1.4,
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  if (_controller.text.isEmpty)
                                    IgnorePointer(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 16,
                                        ),
                                        child: PulsingFadeText(
                                          text: widget.phrase,
                                          minOpacity: 0.25,
                                          maxOpacity: 0.85,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Actions(
                                    actions: {
                                      PasteTextIntent: DoNothingAction(),
                                    },
                                    child: CupertinoTextField(
                                      controller: _controller,
                                      focusNode: _focusNode,
                                      autofocus: true,
                                      enableInteractiveSelection: false,
                                      autocorrect: false,
                                      enableSuggestions: false,
                                      textInputAction: TextInputAction.done,
                                      contextMenuBuilder: (_, _) =>
                                          const SizedBox.shrink(),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 16,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Colors.transparent,
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: -0.2,
                                      ),
                                      cursorColor: AppColors.activeOrange,
                                      onChanged: _onChanged,
                                      onSubmitted: (_) => _submit(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: _errorText != null
                                  ? Text(
                                      _errorText!,
                                      key: ValueKey(_errorText),
                                      style: const TextStyle(
                                        color: AppColors.appleRed,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    )
                                  : Text(
                                      _isExactMatch
                                          ? 'Phrase matched — tap Stop Alarm below!'
                                          : 'Clear input anytime to preview the fading hint.',
                                      key: ValueKey(_isExactMatch),
                                      style: TextStyle(
                                        color: _isExactMatch
                                            ? AppColors.appleGreen
                                            : const Color(0xFFB0B0B8),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  onPressed: _submitting
                                      ? null
                                      : () => Navigator.of(context).pop(false),
                                  child: const Text(
                                    'Back',
                                    style: TextStyle(
                                      color: Color(0xFFB0B0B8),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AnimatedOpacity(
                                    duration:
                                        const Duration(milliseconds: 180),
                                    opacity: _isExactMatch ? 1.0 : 0.45,
                                    child: CupertinoButton(
                                      color: _isExactMatch
                                          ? AppColors.appleGreen
                                          : const Color(0xFF3A3A3C),
                                      borderRadius: BorderRadius.circular(16),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      onPressed: _submitting
                                          ? null
                                          : (_isExactMatch ? _submit : null),
                                      child: Text(
                                        _submitting
                                            ? 'Stopping...'
                                            : 'Stop Alarm',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
