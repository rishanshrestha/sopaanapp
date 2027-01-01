import 'package:flutter/material.dart';
import '../components/custom_bottom_nav_bar.dart';
import 'model/application_tracker_model.dart';
import 'viewmodel/application_tracker_viewmodel.dart';

class ApplicationTrackerScreen extends StatefulWidget {
  const ApplicationTrackerScreen({super.key});

  @override
  State<ApplicationTrackerScreen> createState() =>
      _ApplicationTrackerScreenState();
}

class _ApplicationTrackerScreenState extends State<ApplicationTrackerScreen> {
  final ApplicationTrackerViewModel _viewModel = ApplicationTrackerViewModel();
  String _selectedFilter = 'All';

  final List<String> _statuses = [
    'All',
    'Saved',
    'Applied',
    'Screening',
    'Interview',
    'Offer',
    'Rejected',
  ];

  Color _statusColor(String status) {
    switch (status) {
      case 'Saved':
        return const Color(0xFF6B7280);
      case 'Applied':
        return const Color(0xFF3B82F6);
      case 'Screening':
        return const Color(0xFF8B5CF6);
      case 'Interview':
        return const Color(0xFFF59E0B);
      case 'Offer':
        return const Color(0xFF10B981);
      case 'Rejected':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }

  void _showAddOrEditDialog({ApplicationTrackerItem? item}) {
    final isEditing = item != null;
    final titleController = TextEditingController(text: item?.jobTitle ?? '');
    final companyController = TextEditingController(text: item?.company ?? '');
    final locationController = TextEditingController(text: item?.location ?? 'Remote / Nepal');
    final salaryController = TextEditingController(text: item?.salary ?? 'Competitive');
    final contactController = TextEditingController(text: item?.contactPerson ?? '');
    final notesController = TextEditingController(text: item?.notes ?? '');
    String selectedStatus = item?.status ?? 'Applied';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Application' : 'Add New Application',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Job Title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: companyController,
                  decoration: const InputDecoration(
                    labelText: 'Company Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: locationController,
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: salaryController,
                        decoration: const InputDecoration(
                          labelText: 'Salary / Compensation',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'Application Status',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Saved', 'Applied', 'Screening', 'Interview', 'Offer', 'Rejected']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedStatus = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contactController,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person / Recruiter',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes / Reminders',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      if (titleController.text.trim().isEmpty ||
                          companyController.text.trim().isEmpty) {
                        return;
                      }

                      if (isEditing) {
                        _viewModel.updateApplication(item.copyWith(
                          jobTitle: titleController.text.trim(),
                          company: companyController.text.trim(),
                          location: locationController.text.trim(),
                          salary: salaryController.text.trim(),
                          status: selectedStatus,
                          contactPerson: contactController.text.trim(),
                          notes: notesController.text.trim(),
                        ));
                      } else {
                        _viewModel.addApplication(ApplicationTrackerItem(
                          id: 'app_${DateTime.now().millisecondsSinceEpoch}',
                          jobTitle: titleController.text.trim(),
                          company: companyController.text.trim(),
                          location: locationController.text.trim(),
                          salary: salaryController.text.trim(),
                          status: selectedStatus,
                          appliedDate: DateTime.now(),
                          contactPerson: contactController.text.trim(),
                          notes: notesController.text.trim(),
                        ));
                      }

                      Navigator.pop(context);
                      setState(() {});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF14B8A6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      isEditing ? 'Save Changes' : 'Add Application',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _viewModel.items;
    final filteredItems = _selectedFilter == 'All'
        ? items
        : items.where((i) => i.status == _selectedFilter).toList();

    final appliedCount = items.where((i) => i.status == 'Applied').length;
    final interviewCount = items.where((i) => i.status == 'Interview').length;
    final offerCount = items.where((i) => i.status == 'Offer').length;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 2),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Application Tracker',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0B1220),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: Color(0xFF14B8A6), size: 28),
            tooltip: 'Add Application',
            onPressed: () => _showAddOrEditDialog(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Metrics Header
            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _metricItem('Total', '${items.length}', Icons.work_outline),
                  _metricItem('Applied', '$appliedCount', Icons.send_outlined),
                  _metricItem('Interviews', '$interviewCount', Icons.calendar_today_outlined),
                  _metricItem('Offers', '$offerCount', Icons.celebration_outlined),
                ],
              ),
            ),

            // Status Filter Chips
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _statuses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final status = _statuses[index];
                  final isSelected = _selectedFilter == status;
                  return ChoiceChip(
                    label: Text(status),
                    selected: isSelected,
                    selectedColor: const Color(0xFF14B8A6),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFF4B5563),
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedFilter = status;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Applications List
            Expanded(
              child: filteredItems.isEmpty
                  ? const Center(
                child: Text(
                  'No applications found in this stage.',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                itemCount: filteredItems.length,
                itemBuilder: (context, index) {
                  final item = filteredItems[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: () => _showAddOrEditDialog(item: item),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.jobTitle,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.company,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _statusColor(item.status).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    item.status,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: _statusColor(item.status),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF9CA3AF)),
                                const SizedBox(width: 4),
                                Text(
                                  item.location,
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                                ),
                                const SizedBox(width: 16),
                                const Icon(Icons.payments_outlined, size: 14, color: Color(0xFF9CA3AF)),
                                const SizedBox(width: 4),
                                Text(
                                  item.salary,
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                                ),
                              ],
                            ),
                            if (item.notes.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                item.notes,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Applied: ${item.appliedDate.month}/${item.appliedDate.day}/${item.appliedDate.year}',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF9CA3AF)),
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF9CA3AF)),
                                  onSelected: (newStatus) {
                                    _viewModel.updateStatus(item.id, newStatus);
                                    setState(() {});
                                  },
                                  itemBuilder: (context) => ['Saved', 'Applied', 'Screening', 'Interview', 'Offer', 'Rejected']
                                      .map((s) => PopupMenuItem(value: s, child: Text('Move to $s')))
                                      .toList(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricItem(String label, String count, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 4),
        Text(
          count,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}
