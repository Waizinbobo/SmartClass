import 'package:flutter/material.dart';
import '../widgets/app_shell.dart';
import 'students_screen_ui.dart';
import 'events_screen_ui.dart';
import 'class_screen_ui.dart';
import 'presentation_management_screen.dart';
import 'settings_screen.dart';
import '../services/database_service.dart';

class HomeScreenUI extends StatefulWidget {
  const HomeScreenUI({super.key});

  @override
  State<HomeScreenUI> createState() => _HomeScreenUIState();
}

class _HomeScreenUIState extends State<HomeScreenUI>
    with SingleTickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double> fadeAnimation;
  
  int _currentIndex = 0; // Bottom navigation index
  
  String currentClassName = "Education College";
  final DatabaseService _db = DatabaseService();
  
  // Dynamic data
  int _totalClasses = 0;
  int _totalStudents = 0;
  int _totalEvents = 0;
  int _totalPresentations = 0;
  List<Map<String, dynamic>> _classesWithStudentCount = [];
  List<Map<String, dynamic>> _upcomingEvents = [];
  List<Map<String, dynamic>> _presentationOverview = [];
  List<Map<String, dynamic>> _recentActivities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _controller.forward();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final db = await _db.database;
      
      // Get total counts
      final classes = await db.rawQuery('SELECT COUNT(*) as count FROM classes');
      final students = await db.rawQuery('SELECT COUNT(*) as count FROM students');
      final events = await db.rawQuery('SELECT COUNT(*) as count FROM events');
      final presentations = await db.rawQuery('SELECT COUNT(*) as count FROM presentations');
      
      // Get classes with student count
      final classesData = await db.rawQuery('''
        SELECT c.*, COUNT(s.stu_id) as student_count
        FROM classes c
        LEFT JOIN students s ON c.id = s.class_id
        GROUP BY c.id
        ORDER BY c.created_at DESC
      ''');
      
      // Get upcoming events (sorted by date)
      final eventsData = await db.query(
        'events',
        orderBy: 'created_at ASC',
        limit: 5,
      );
      
      // Get presentation overview (grouped by type)
      final presentationsData = await db.rawQuery('''
        SELECT pt.name as subject, COUNT(p.id) as total_groups
        FROM presentation_types pt
        LEFT JOIN presentations p ON pt.id = p.presentation_type_id
        GROUP BY pt.id
      ''');
      
      // Get recent activities (simulated for now)
      final activities = <Map<String, dynamic>>[];
      
      if (!mounted) return;
      setState(() {
        _totalClasses = classes.first['count'] as int? ?? 0;
        _totalStudents = students.first['count'] as int? ?? 0;
        _totalEvents = events.first['count'] as int? ?? 0;
        _totalPresentations = presentations.first['count'] as int? ?? 0;
        _classesWithStudentCount = classesData;
        _upcomingEvents = eventsData;
        _presentationOverview = presentationsData;
        _recentActivities = activities;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // AppBar
  PreferredSizeWidget buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(80),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth > 600;
          final isDesktop = constraints.maxWidth > 1200;
          
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : isTablet ? 24 :16,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            "Hi, Teacher ?",
                            style: TextStyle(
                              fontSize: isDesktop ? 18 : isTablet ? 17 : 14, 
                              color: Colors.grey,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        SizedBox(height: isDesktop ? 8 : 4),
                        Flexible(
                          child: Text(
                            "Education College Dashboard",
                            style: TextStyle(
                              fontSize: isDesktop ? 26 : isTablet ? 24 : 16,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Colors.blue, Colors.purple],
                      ),
                    ),
                    child: CircleAvatar(
                      radius: isDesktop ? 28 : isTablet ? 25 : 18,
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.person, 
                        color: Colors.blue,
                        size: isDesktop ? 28 : isTablet ? 24 : 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Main Card
  Widget buildMainCard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 600;
        final isDesktop = constraints.maxWidth > 1200;
        
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isDesktop ? 30 : isTablet ? 25 : 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              colors: [Color(0xFF4A90E2), Color(0xFF6A5AE0)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.3),
                blurRadius: isDesktop ? 20 : 15,
                offset: Offset(0, isDesktop ? 12 : 8),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "My Class",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: isDesktop ? 18 : isTablet ? 17 : 16,
                ),
              ),
              SizedBox(height: isDesktop ? 15 : 10),
              Text(
                currentClassName,
                style: TextStyle(
                  fontSize: isDesktop ? 32 : isTablet ? 28 : 26,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: isDesktop ? 15 : 10),
              Row(
                children: [
                  Text(
                    "5 Students",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: isDesktop ? 18 : isTablet ? 16 : 14,
                    ),
                  ),
                  SizedBox(width: isDesktop ? 30 : 20),
                  Text(
                    "3 Events",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: isDesktop ? 18 : isTablet ? 16 : 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Overview Section
  Widget buildOverviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Overview",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildOverviewCard(
                      "Total Classes",
                      _loading ? "..." : "$_totalClasses",
                      Icons.class_,
                      const Color(0xFF6A5AE0),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildOverviewCard(
                      "Total Students",
                      _loading ? "..." : "$_totalStudents",
                      Icons.people,
                      Colors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: _buildOverviewCard(
                      "Total Events",
                      _loading ? "..." : "$_totalEvents",
                      Icons.event,
                      Colors.purple,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildOverviewCard(
                      "Total Presentations",
                      _loading ? "..." : "$_totalPresentations",
                      Icons.slideshow,
                      Colors.orange,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // Quick Actions Section
  Widget buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Quick Actions",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 5,
            childAspectRatio: 1,
            mainAxisSpacing: 15,
            crossAxisSpacing: 15,
            children: [
              _buildQuickAction(
                "Add Class",
                Icons.class_,
                const Color(0xFF6A5AE0),
                () => setState(() => _currentIndex = 1),
              ),
              _buildQuickAction(
                "Add Student",
                Icons.person_add,
                Colors.blue,
                () => setState(() => _currentIndex = 2),
              ),
              _buildQuickAction(
                "Add Event",
                Icons.event,
                Colors.purple,
                () => setState(() => _currentIndex = 3),
              ),
              _buildQuickAction(
                "Add Presentation",
                Icons.slideshow,
                Colors.orange,
                () => setState(() => _currentIndex = 4),
              ),
              _buildQuickAction(
                "Backup",
                Icons.backup,
                Colors.green,
                () => setState(() => _currentIndex = 5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Class Statistics Section
  Widget buildClassStatisticsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Class Statistics",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _classesWithStudentCount.isEmpty
                  ? const Center(
                      child: Text(
                        "No classes found",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _classesWithStudentCount.length,
                      itemBuilder: (context, index) {
                        final classData = _classesWithStudentCount[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  classData['name'] as String? ?? 'Unknown',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A1D26),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6A5AE0).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  "${classData['student_count'] ?? 0} Students",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF6A5AE0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // Upcoming Events Section
  Widget buildUpcomingEventsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Upcoming Events",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _upcomingEvents.isEmpty
                  ? const Center(
                      child: Text(
                        "No upcoming events",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _upcomingEvents.length,
                      itemBuilder: (context, index) {
                        final event = _upcomingEvents[index];
                        final eventDate = DateTime.parse(event['created_at'] as String);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.purple.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.event,
                                  color: Colors.purple,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      event['title'] as String? ?? 'Unknown',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1A1D26),
                                      ),
                                    ),
                                    Text(
                                      "${eventDate.day}/${eventDate.month}/${eventDate.year}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF6B7280),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // Presentation Overview Section
  Widget buildPresentationOverviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Presentation Overview",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _presentationOverview.isEmpty
                  ? const Center(
                      child: Text(
                        "No presentations found",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _presentationOverview.length,
                      itemBuilder: (context, index) {
                        final pres = _presentationOverview[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  pres['subject'] as String? ?? 'Unknown',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A1D26),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  "${pres['total_groups'] ?? 0} Groups",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // Recent Activities Section
  Widget buildRecentActivitiesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Recent Activities",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: _recentActivities.isEmpty
              ? const Center(
                  child: Text(
                    "No recent activities",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _recentActivities.length,
                  itemBuilder: (context, index) {
                    final activity = _recentActivities[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              activity['description'] as String? ?? '',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  double _horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width > 1200) return 32;
    if (width > 600) return 24;
    return 16;
  }

  @override
  Widget build(BuildContext context) {
    final hPad = _horizontalPadding(context);
    final topPad = MediaQuery.sizeOf(context).width > 1200 ? 24.0 : 16.0;

    return AppShell(
      appBar: buildAppBar(),
      currentIndex: _currentIndex,
      onIndexChanged: (index) => setState(() => _currentIndex = index),
      pages: [
        // Overview
        AppTabPage(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            AppShell.contentBottomInset(context),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildMainCard(),
                SizedBox(height: topPad),
                buildOverviewSection(),
                SizedBox(height: topPad),
                buildQuickActionsSection(),
                SizedBox(height: topPad),
                buildClassStatisticsSection(),
                SizedBox(height: topPad),
                buildUpcomingEventsSection(),
                SizedBox(height: topPad),
                buildPresentationOverviewSection(),
                SizedBox(height: topPad),
                buildRecentActivitiesSection(),
              ],
            ),
          ),
        ),
        // Class
        AppTabPage(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            AppShell.contentBottomInset(context),
          ),
          child: const ClassScreenUI(),
        ),
        // Students
        AppTabPage(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            AppShell.contentBottomInset(context),
          ),
          child: const StudentsScreenUI(),
        ),
        // Events
        AppTabPage(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            AppShell.contentBottomInset(context),
          ),
          child: const EventsScreenUI(),
        ),
        // Presentations — fills height; inner tabs scroll
        Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            AppShell.contentBottomInset(context),
          ),
          child: const PresentationManagementScreen(),
        ),
        // Settings
        AppTabPage(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            AppShell.contentBottomInset(context),
          ),
          child: const SettingsScreen(),
        ),
      ],
    );
  }
}
