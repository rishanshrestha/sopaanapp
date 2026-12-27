import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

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

Future<void> openCvPdf(
  List<int> pdfBytes,
  String fileName,
) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/$fileName');
  await file.writeAsBytes(pdfBytes, flush: true);
  await OpenFilex.open(file.path);
}
