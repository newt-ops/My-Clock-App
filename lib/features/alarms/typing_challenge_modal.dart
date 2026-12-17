import 'dart:math' as math;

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
  late final List<String> _words;
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final List<FocusNode> _keyListenerNodes;
  final ShakeController _shakeController = ShakeController();

  int _focusedIndex = 0;
  int _attempts = 0;
  bool _hasError = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final split = widget.phrase
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    _words = split.isEmpty ? ['awake'] : split;
    _controllers = List.generate(_words.length, (_) => TextEditingController());
    _focusNodes = List.generate(_words.length, (i) {
      final node = FocusNode();
      node.addListener(() {
        if (node.hasFocus && mounted) {
          setState(() => _focusedIndex = i);
        }
      });
      return node;
    });
    _keyListenerNodes = List.generate(
      _words.length,
      (_) => FocusNode(skipTraversal: true),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusNodes.isNotEmpty) {
        _focusNodes.first.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    for (final k in _keyListenerNodes) {
      k.dispose();
    }
    _shakeController.dispose();
    super.dispose();
  }

  bool _isWordMatched(int i) =>
      _controllers[i].text.trim().toLowerCase() == _words[i].toLowerCase();

  bool get _allWordsMatched {
    for (var i = 0; i < _words.length; i++) {
      if (!_isWordMatched(i)) return false;
    }
    return true;
  }

  void _onWordChanged(int index, String value) {
    // If user typed a trailing space to jump to the next word, strip it cleanly
    final hadSpace = value.endsWith(' ');
    if (hadSpace) {
      final cleaned = value.trimRight();
      _controllers[index].value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: cleaned.length),
      );
    }

    setState(() => _hasError = false);

    if ((_isWordMatched(index) || hadSpace) && index + 1 < _words.length) {
      if (_isWordMatched(index)) {
        HapticFeedback.selectionClick();
        _focusNodes[index + 1].requestFocus();
      } else if (hadSpace && _controllers[index].text.trim().isNotEmpty) {
        _focusNodes[index + 1].requestFocus();
      }
    }
  }

  void _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_allWordsMatched) {
      var firstWrong = -1;
      for (var i = 0; i < _words.length; i++) {
        if (!_isWordMatched(i)) {
          _controllers[i].clear();
          if (firstWrong == -1) firstWrong = i;
        }
      }
      setState(() {
        _attempts++;
        _hasError = true;
      });
      HapticFeedback.heavyImpact();
      _shakeController.shake();
      if (firstWrong != -1) {
        _focusNodes[firstWrong].requestFocus();
      }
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
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: ShakeWidget(
                      controller: _shakeController,
                      child: GlassCard(
                        blur: 18,
                        tintColor:
                            const Color(0xFF1C1C1E).withValues(alpha: 0.86),
                        borderColor: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(28),
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.activeOrange
                                        .withValues(alpha: 0.18),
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
                                  child: Text(
                                    'Type Phrase',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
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
                                      '$_attempts',
                                      style: const TextStyle(
                                        color: AppColors.appleRed,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            // 1 PIN-style focused box per word; target word always stays visible
                            Wrap(
                              spacing: 10,
                              runSpacing: 12,
                              alignment: WrapAlignment.center,
                              children: List.generate(_words.length, (i) {
                                final word = _words[i];
                                final matched = _isWordMatched(i);
                                final focused = _focusedIndex == i;
                                final boxWidth = math.max(
                                  74.0,
                                  word.length * 13.5 + 30.0,
                                );

                                final borderColor = matched
                                    ? AppColors.appleGreen
                                    : (_hasError
                                        ? AppColors.appleRed
                                        : (focused
                                            ? AppColors.activeOrange
                                            : Colors.white
                                                .withValues(alpha: 0.14)));

                                final fillColor = matched
                                    ? AppColors.appleGreen
                                        .withValues(alpha: 0.14)
                                    : (focused
                                        ? AppColors.activeOrange
                                            .withValues(alpha: 0.10)
                                        : Colors.black.withValues(alpha: 0.34));

                                return GestureDetector(
                                  onTap: () => _focusNodes[i].requestFocus(),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    width: boxWidth,
                                    padding: const EdgeInsets.fromLTRB(
                                      8,
                                      8,
                                      8,
                                      6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: fillColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: borderColor,
                                        width: focused || matched ? 1.7 : 1.1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Always-visible fading target word (never hidden while typing)
                                        matched
                                            ? Text(
                                                word,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AppColors.appleGreen,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              )
                                            : PulsingFadeText(
                                                text: word,
                                                minOpacity: 0.38,
                                                maxOpacity: 0.85,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                        const SizedBox(height: 4),
                                        KeyboardListener(
                                          focusNode: _keyListenerNodes[i],
                                          onKeyEvent: (event) =>
                                              _handleKeyEvent(i, event),
                                          child: Actions(
                                            actions: {
                                              PasteTextIntent:
                                                  DoNothingAction(),
                                            },
                                            child: CupertinoTextField(
                                              controller: _controllers[i],
                                              focusNode: _focusNodes[i],
                                              textAlign: TextAlign.center,
                                              enableInteractiveSelection: false,
                                              autocorrect: false,
                                              enableSuggestions: false,
                                              textInputAction:
                                                  i == _words.length - 1
                                                      ? TextInputAction.done
                                                      : TextInputAction.next,
                                              contextMenuBuilder: (_, _) =>
                                                  const SizedBox.shrink(),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: 4,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: Colors.transparent,
                                              ),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: -0.2,
                                              ),
                                              cursorColor:
                                                  AppColors.activeOrange,
                                              onChanged: (val) =>
                                                  _onWordChanged(i, val),
                                              onSubmitted: (_) {
                                                if (i + 1 < _words.length &&
                                                    !_allWordsMatched) {
                                                  _focusNodes[i + 1]
                                                      .requestFocus();
                                                } else {
                                                  _submit();
                                                }
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 20),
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
                                    opacity: _allWordsMatched ? 1.0 : 0.45,
                                    child: CupertinoButton(
                                      color: _allWordsMatched
                                          ? AppColors.appleGreen
                                          : const Color(0xFF3A3A3C),
                                      borderRadius: BorderRadius.circular(16),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      onPressed: _submitting
                                          ? null
                                          : (_allWordsMatched ? _submit : null),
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
