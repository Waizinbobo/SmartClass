import 'package:flutter/material.dart';
import 'class_detail_screen.dart';
import '../services/database_service.dart';

class ClassScreenUI extends StatefulWidget {
  const ClassScreenUI({super.key});

  @override
  State<ClassScreenUI> createState() => _ClassScreenUIState();
}

class _ClassScreenUIState extends State<ClassScreenUI> {
  final DatabaseService _dbService = DatabaseService();
  List<Map<String, dynamic>> classes = [];
  int? currentClassId;
  String currentClassName = "No Class";
  String currentClassDescription = "";
  String currentClassCreatedAt = "";
  String currentTeacherName = "";
  String currentRoomNumber = "";

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    final loadedClasses = await _dbService.getClasses();
    print('Loaded classes: ${loadedClasses.length}');
    print('Classes data: $loadedClasses');
    setState(() {
      classes = loadedClasses;
      if (classes.isNotEmpty) {
        currentClassId = classes.first['id'];
        currentClassName = classes.first['name'];
        currentClassDescription = classes.first['description'] ?? '';
        currentClassCreatedAt = classes.first['created_at'] ?? '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Class Management",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4A90E2),
                ),
              ),
              IconButton(
                onPressed: _showCreateClassDialog,
                icon: const Icon(Icons.add_circle, color: Color(0xFF4A90E2)),
                tooltip: 'Create New Class',
              ),
            ],
          ),
          const SizedBox(height: 15),
          if (classes.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.class_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No classes yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Click the + button to create your first class',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 540,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: classes.length,
                itemBuilder: (context, index) {
                  final classData = classes[index];
                  final isSelected = classData['id'] == currentClassId;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: isSelected ? 4 : 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isSelected
                          ? const BorderSide(color: Color(0xFF4A90E2), width: 2)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      onTap: () {
                        setState(() {
                          currentClassId = classData['id'];
                          currentClassName = classData['name'];
                          currentClassDescription = classData['description'] ?? '';
                          currentClassCreatedAt = classData['created_at'] ?? '';
                          currentTeacherName = classData['teacher_name'] ?? '';
                          currentRoomNumber = classData['room_number'] ?? '';
                        });
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ClassDetailScreen(classData: classData),
                          ),
                        ).then((result) {
                          if (result == 'delete') {
                            _loadClasses();
                          } else if (result == 'edit') {
                            _loadClasses();
                          }
                        });
                      },
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        classData['name'],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? const Color(0xFF4A90E2) : Colors.black,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (classData['description'] != null && classData['description'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                classData['description'],
                                style: const TextStyle(fontSize: 14, color: Colors.grey),
                              ),
                            ),
                          if (classData['teacher_name'] != null && classData['teacher_name'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                'Teacher: ${classData['teacher_name']}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ),
                          if (classData['room_number'] != null && classData['room_number'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                'Room: ${classData['room_number']}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Created: ${classData['created_at']}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.orange),
                            onPressed: () {
                              setState(() {
                                currentClassId = classData['id'];
                                currentClassName = classData['name'];
                                currentClassDescription = classData['description'] ?? '';
                                currentTeacherName = classData['teacher_name'] ?? '';
                                currentRoomNumber = classData['room_number'] ?? '';
                              });

                              _showEditClassDialog();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                currentClassId = classData['id'];
                                currentClassName = classData['name'];
                              });
                              _showDeleteClassDialog();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
    );
  }

  // Create Class Dialog
  void _showCreateClassDialog() {
    final classNameController = TextEditingController();
    final descriptionController = TextEditingController();
    final teacherNameController = TextEditingController();
    final roomNumberController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Class'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter the details for your new class',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: classNameController,
                decoration: InputDecoration(
                  labelText: 'Class Name *',
                  hintText: 'e.g., Section-A, Class 10, Computer Science',
                  prefixIcon: const Icon(Icons.class_, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Color(0xFF4A90E2)),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'e.g., Computer Science - Batch 2024',
                  prefixIcon: const Icon(Icons.description, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Color(0xFF4A90E2)),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: teacherNameController,
                decoration: InputDecoration(
                  labelText: 'Teacher Name (Optional)',
                  hintText: 'e.g., John Doe',
                  prefixIcon: const Icon(Icons.person, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Color(0xFF4A90E2)),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: roomNumberController,
                decoration: InputDecoration(
                  labelText: 'Room Number (Optional)',
                  hintText: 'e.g., Lab-301, Room 101',
                  prefixIcon: const Icon(Icons.room, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Color(0xFF4A90E2)),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final className = classNameController.text.trim();
              final description = descriptionController.text.trim();
              final teacherName = teacherNameController.text.trim();
              final roomNumber = roomNumberController.text.trim();
              if (className.isNotEmpty) {
                try {
                  final classData = {
                    'name': className,
                    'description': description,
                    'created_at': DateTime.now().toIso8601String(),
                    'teacher_name': teacherName,
                    'room_number': roomNumber,
                  };
                  await _dbService.insertClass(classData);
                  await _loadClasses();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Class "$className" created successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error creating class: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a class name'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4A90E2),
              foregroundColor: Colors.white,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  // Edit Class Dialog
  void _showEditClassDialog() {
    if (currentClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No class selected to edit'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    final classNameController = TextEditingController(text: currentClassName);
    final descriptionController = TextEditingController(text: currentClassDescription);
    final teacherNameController =
    TextEditingController(text: currentTeacherName);
    final roomNumberController =
    TextEditingController(text: currentRoomNumber);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Class'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Update the class details',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: classNameController,
                decoration: InputDecoration(
                  labelText: 'Class Name',
                  hintText: 'Enter new class name',
                  prefixIcon: const Icon(Icons.edit, color: Colors.orange),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Enter class description',
                  prefixIcon: const Icon(Icons.description, color: Colors.orange),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: teacherNameController,
                decoration: InputDecoration(
                  labelText: 'Teacher Name (Optional)',
                  hintText: 'e.g., John Doe',
                  prefixIcon: const Icon(Icons.person, color: Colors.orange),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: roomNumberController,
                decoration: InputDecoration(
                  labelText: 'Room Number (Optional)',
                  hintText: 'e.g., Lab-301, Room 101',
                  prefixIcon: const Icon(Icons.room, color: Colors.orange),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final className = classNameController.text.trim();
              final description = descriptionController.text.trim();
              final teacherName = teacherNameController.text.trim();
              final roomNumber = roomNumberController.text.trim();
              if (className.isNotEmpty) {
                final classData = {
                  'name': className,
                  'description': description,
                  'teacher_name': teacherName,
                  'room_number': roomNumber,
                };
                await _dbService.updateClass(currentClassId!, classData);
                await _loadClasses();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Class updated to "$className" successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a class name'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  // Delete Class Dialog
  void _showDeleteClassDialog() {
    if (currentClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No class selected to delete'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Class'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_rounded,
              color: Colors.red,
              size: 48,
            ),
            const SizedBox(height: 15),
            const Text(
              'Are you sure you want to delete this class?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Class: $currentClassName',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            const Text(
              'This action cannot be undone. All students and events will be deleted.',
              style: TextStyle(color: Colors.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _dbService.deleteClass(currentClassId!);
              await _loadClasses();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Class deleted successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
