import 'package:flutter/material.dart';
import 'students_detail_screen.dart';
import '../services/database_service.dart';

class StudentsScreenUI extends StatefulWidget {
  const StudentsScreenUI({super.key});

  @override
  State<StudentsScreenUI> createState() => _StudentsScreenUIState();
}

class _StudentsScreenUIState extends State<StudentsScreenUI> {
  final DatabaseService _dbService = DatabaseService();
  
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> classes = [];
  int? selectedClassId;
  String searchQuery = "";
  final FocusNode _searchFocusNode = FocusNode();
  
  @override
  void initState() {
    super.initState();
    _loadClasses();
  }
  
  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }
  
  Future<void> _loadClasses() async {
    final loadedClasses = await _dbService.getClasses();
    setState(() {
      classes = loadedClasses;
      if (classes.isNotEmpty) {
        selectedClassId = classes.first['id'];
        _loadStudents();
      }
    });
  }
  
  Future<void> _loadStudents() async {
    if (selectedClassId == null) return;
    
    List<Map<String, dynamic>> loadedStudents;
    if (searchQuery.isNotEmpty) {
      loadedStudents = await _dbService.searchStudents(selectedClassId!, searchQuery);
    } else {
      loadedStudents = await _dbService.getStudents(selectedClassId!);
    }
    
    setState(() {
      students = loadedStudents;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Students Management",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A90E2),
              ),
            ),
            IconButton(
              onPressed: _showAddStudentDialog,
              icon: const Icon(Icons.add_circle, color: Color(0xFF4A90E2)),
              tooltip: 'Add New Student',
            ),
          ],
        ),
        const SizedBox(height: 15),
        
        // Class Selector
        if (classes.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 4,
                ),
              ],
            ),
            child: DropdownButtonFormField<int>(
              value: selectedClassId,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                labelText: 'Select Class',
              ),
              items: classes.map<DropdownMenuItem<int>>((cls) {
                return DropdownMenuItem<int>(
                  value: cls['id'] as int,
                  child: Text(cls['name'].toString()),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedClassId = value;
                });
                _searchFocusNode.unfocus();
                _loadStudents();
              },
            ),
          ),
        
        const SizedBox(height: 15),
        
        // Search Bar
        TextField(
          focusNode: _searchFocusNode,
          decoration: InputDecoration(
            hintText: 'Search students by name...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        searchQuery = "";
                      });
                      _loadStudents();
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            filled: true,
            fillColor: Colors.grey[50],
          ),
          onChanged: (value) {
            setState(() {
              searchQuery = value;
            });
            _loadStudents();
          },
        ),
        
        const SizedBox(height: 15),
        
        if (classes.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  Icons.class_outlined,
                  size: 48,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 10),
                const Text(
                  "No Classes Yet",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Create a class first to add students",
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          )
        else if (students.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  Icons.people_outline,
                  size: 48,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 10),
                const Text(
                  "No Students Yet",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Add your first student to get started",
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 15),
                ElevatedButton.icon(
                  onPressed: _showAddStudentDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Student'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A90E2),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 440,
            child: ListView.builder(
              itemCount: students.length,
              itemBuilder: (context, index) {
                final student = students[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.white, const Color(0xFFF8FAFC)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6A5AE0).withOpacity(0.1),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                    border: Border.all(
                      color: const Color(0xFF6A5AE0).withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6A5AE0), Color(0xFF4A90E2)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6A5AE0).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          student['roll_no']?.toString().isNotEmpty == true
                              ? student['roll_no'].toString().substring(0, 1).toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      student['stu_name']?.toString() ?? 'Unknown',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.numbers, size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                'Roll: ${student['roll_no']?.toString() ?? 'N/A'}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                          if (student['ph_no']?.toString().isNotEmpty == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Row(
                                children: [
                                  Icon(Icons.phone, size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    student['ph_no'] ?? '',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Color(0xFF6A5AE0)),
                      onSelected: (value) {
                        switch (value) {
                          case 'view':
                            _showViewStudentDialog(student);
                            break;
                          case 'edit':
                            _showEditStudentDialog(student);
                            break;
                          case 'delete':
                            _showDeleteStudentDialog(student);
                            break;
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'view',
                          child: Row(
                            children: [
                              Icon(Icons.visibility, color: Colors.blue, size: 20),
                              SizedBox(width: 12),
                              Text('View Details'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: Colors.orange, size: 20),
                              SizedBox(width: 12),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red, size: 20),
                              SizedBox(width: 12),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  // View Student Dialog
  void _showViewStudentDialog(Map<String, dynamic> student) {
    _searchFocusNode.unfocus();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Student Details'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow(Icons.person, 'Student Name', student['stu_name']?.toString() ?? 'N/A'),
              _buildDetailRow(Icons.numbers, 'Roll Number', student['roll_no']?.toString() ?? 'N/A'),
              _buildDetailRow(Icons.phone, 'Phone Number', student['ph_no']?.toString() ?? 'N/A'),
              _buildDetailRow(Icons.location_on, 'Address', student['address']?.toString() ?? 'N/A'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF4A90E2), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Add Student Dialog
  void _showAddStudentDialog() {
    _searchFocusNode.unfocus();
    if (selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a class first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    final nameController = TextEditingController();
    final rollController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Student'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter student details',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Name *',
                  hintText: 'Enter student name',
                  prefixIcon: const Icon(Icons.person, color: Color(0xFF4A90E2)),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: rollController,
                decoration: InputDecoration(
                  labelText: 'Roll Number *',
                  hintText: 'Enter roll number',
                  prefixIcon: const Icon(Icons.numbers, color: Color(0xFF4A90E2)),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  hintText: 'Enter phone number (optional)',
                  prefixIcon: const Icon(Icons.phone, color: Color(0xFF4A90E2)),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: 'Address',
                  hintText: 'Enter address (optional)',
                  prefixIcon: const Icon(Icons.location_on, color: Color(0xFF4A90E2)),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                maxLines: 2,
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
              final name = nameController.text.trim();
              final roll = rollController.text.trim();
              final phone = phoneController.text.trim();
              final address = addressController.text.trim();
              
              if (name.isNotEmpty && roll.isNotEmpty) {
                try {
                  final studentData = {
                    'stu_name': name,
                    'roll_no': roll,
                    'ph_no': phone.isEmpty ? null : phone,
                    'address': address.isEmpty ? null : address,
                    'class_id': selectedClassId,
                  };
                  
                  await _dbService.insertStudent(studentData);
                  await _loadStudents();
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Student "$name" added successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error adding student: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill all required fields'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4A90E2),
              foregroundColor: Colors.white,
            ),
            child: const Text('Add Student'),
          ),
        ],
      ),
    );
  }

  // Edit Student Dialog
  void _showEditStudentDialog(Map<String, dynamic> student) {
    _searchFocusNode.unfocus();
    final nameController = TextEditingController(text: student['stu_name']?.toString() ?? '');
    final rollController = TextEditingController(text: student['roll_no']?.toString() ?? '');
    final phoneController = TextEditingController(text: student['ph_no']?.toString() ?? '');
    final addressController = TextEditingController(text: student['address']?.toString() ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Student'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.person, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: rollController,
                decoration: InputDecoration(
                  labelText: 'Roll Number',
                  prefixIcon: Icon(Icons.numbers, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: 'Address',
                  prefixIcon: Icon(Icons.location_on, color: Color(0xFF4A90E2)),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                maxLines: 2,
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
              final name = nameController.text.trim();
              final roll = rollController.text.trim();
              final phone = phoneController.text.trim();
              final address = addressController.text.trim();
              
              if (name.isNotEmpty && roll.isNotEmpty) {
                try {
                  final studentData = {
                    'stu_name': name,
                    'roll_no': roll,
                    'ph_no': phone.isEmpty ? null : phone,
                    'address': address.isEmpty ? null : address,
                  };
                  
                  await _dbService.updateStudent(student['stu_id'], studentData);
                  await _loadStudents();
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Student updated successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error updating student: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill all required fields'),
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

  // Delete Student Dialog
  void _showDeleteStudentDialog(Map<String, dynamic> student) {
    _searchFocusNode.unfocus();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Student'),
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
              'Are you sure you want to delete this student?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Name: ${student['stu_name']}',
              style: const TextStyle(color: Colors.grey),
            ),
            Text(
              'Roll: ${student['roll_no']}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            const Text(
              'This action cannot be undone.',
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
              try {
                await _dbService.deleteStudent(student['stu_id']);
                await _loadStudents();
                
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Student deleted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error deleting student: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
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
