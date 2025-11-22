import 'package:flutter/foundation.dart';
import '../data/inquiry.dart';
import '../data/inquiries_repository.dart';

class InquiryController extends ChangeNotifier {
  InquiryController({InquiryRepository? repo})
      : _repo = repo ?? InquiryRepository();
  final InquiryRepository _repo;

  bool _isSubmitting = false;
  String? _lastError;

  bool get isSubmitting => _isSubmitting;
  String? get lastError => _lastError;

  Future<Inquiry?> submit(InquiryCreate input) async {
    try {
      _isSubmitting = true;
      _lastError = null;
      notifyListeners();
      final result = await _repo.create(input);
      return result;
    } catch (e) {
      _lastError = e.toString();
      rethrow;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<List<Inquiry>> loadMine() => _repo.mine();
}
