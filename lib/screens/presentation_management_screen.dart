import 'package:flutter/material.dart';
import 'presentation_types_screen.dart';
import 'presentations_screen.dart';

class PresentationManagementScreen extends StatefulWidget {
  const PresentationManagementScreen({super.key});

  @override
  State<PresentationManagementScreen> createState() => _PresentationManagementScreenState();
}

class _PresentationManagementScreenState extends State<PresentationManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: const Color(0xFF6A5AE0),
            labelColor: const Color(0xFF6A5AE0),
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(text: 'Types'),
              Tab(text: 'Presentations'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TabBarView(
              controller: _tabController,
              children: const [
                PresentationTypesScreen(),
                PresentationsScreen(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
