import 'package:flutter/foundation.dart';

import '../model/cv_upload_model.dart';
import '../repo/cv_upload_repository.dart';

class CvUploadViewModel extends ChangeNotifier {
  final CvUploadRepository _repository;

  CvUploadViewModel({CvUploadRepository? repository})
      : _repository = repository ?? CvUploadRepository();

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  Map<String, dynamic>? _analysis;
  Map<String, dynamic>? get analysis => _analysis;

  Future<void> uploadCv(CvUploadModel cv) async {
    _isSaving = true;
    notifyListeners();
    try {
      _analysis = await _repository.uploadCv(cv);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
