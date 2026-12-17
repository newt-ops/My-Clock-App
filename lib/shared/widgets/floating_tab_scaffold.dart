import 'package:flutter/material.dart';

import '../models/tab_item.dart';
import 'floating_tab_bar.dart';

class FloatingTabScaffold extends StatefulWidget {
  final List<TabItem> items;
  final List<Widget> pages;
  final int initialIndex;
  final ValueChanged<int>? onTabChanged;
  final bool enableBlur;

  const FloatingTabScaffold({
    super.key,
    required this.items,
    required this.pages,
    this.initialIndex = 0,
    this.onTabChanged,
    this.enableBlur = true,
  });

  @override
  State<FloatingTabScaffold> createState() => _FloatingTabScaffoldState();
}

class _FloatingTabScaffoldState extends State<FloatingTabScaffold> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    if (index == _currentIndex) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
    setState(() => _currentIndex = index);
    widget.onTabChanged?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: widget.pages,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: FloatingTabBar(
                      currentIndex: _currentIndex,
                      items: widget.items,
                      enableBlur: widget.enableBlur,
                      onChanged: _onTabChanged,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
