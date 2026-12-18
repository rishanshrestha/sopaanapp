class JobFilterModel {
  final String searchQuery;
  final String location;
  final String jobType;
  final String experienceLevel;
  final double minSalary;
  final List<String> selectedSkills;
  final bool savedOnly;

  const JobFilterModel({
    this.searchQuery = '',
    this.location = 'All',
    this.jobType = 'All',
    this.experienceLevel = 'All',
    this.minSalary = 0,
    this.selectedSkills = const [],
    this.savedOnly = false,
  });

  bool get isEmpty =>
      searchQuery.trim().isEmpty &&
      location == 'All' &&
      jobType == 'All' &&
      experienceLevel == 'All' &&
      minSalary == 0 &&
      selectedSkills.isEmpty &&
      !savedOnly;

  int get activeFilterCount {
    int count = 0;
    if (location != 'All') count++;
    if (jobType != 'All') count++;
    if (experienceLevel != 'All') count++;
    if (minSalary > 0) count++;
    if (selectedSkills.isNotEmpty) count += selectedSkills.length;
    if (savedOnly) count++;
    return count;
  }

  JobFilterModel copyWith({
    String? searchQuery,
    String? location,
    String? jobType,
    String? experienceLevel,
    double? minSalary,
    List<String>? selectedSkills,
    bool? savedOnly,
  }) {
    return JobFilterModel(
      searchQuery: searchQuery ?? this.searchQuery,
      location: location ?? this.location,
      jobType: jobType ?? this.jobType,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      minSalary: minSalary ?? this.minSalary,
      selectedSkills: selectedSkills ?? this.selectedSkills,
      savedOnly: savedOnly ?? this.savedOnly,
    );
  }

  JobFilterModel reset() {
    return const JobFilterModel();
  }
}
