class CvUploadModel {
  final String fileName;
  final String url;
  final String targetRole;
  final List<String> skills;
  final List<String> projects;
  final String uploadedBy;

  const CvUploadModel({
    required this.fileName,
    required this.url,
    this.targetRole = '',
    this.skills = const [],
    this.projects = const [],
    this.uploadedBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'fileName': fileName,
      'url': url,
      'targetRole': targetRole,
      'skills': skills,
      'projects': projects,
      'uploadedBy': uploadedBy,
    };
  }
}
