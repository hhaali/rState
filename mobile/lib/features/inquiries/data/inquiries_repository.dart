import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import 'inquiry.dart';

class InquiryRepository {
  InquiryRepository({Dio? dio}) : _dio = dio ?? DioClient.instance.dio;
  final Dio _dio;

  Future<Inquiry> create(InquiryCreate input) async {
    final res = await _dio.post('inquiries/', data: input.toJson());
    return Inquiry.fromJson(res.data as Map<String, dynamic>);
    // If backend returns 201 with body = created inquiry, this works directly.
  }

  Future<List<Inquiry>> mine() async {
    final res = await _dio.get('inquiries/', queryParameters: {'mine': '1'});
    final list = (res.data as List?) ?? const [];
    return list
        .map((e) => Inquiry.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
