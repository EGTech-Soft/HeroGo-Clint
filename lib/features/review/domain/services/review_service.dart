import 'package:tayer/common/models/response_model.dart';
import 'package:tayer/features/review/domain/models/review_body_model.dart';
import 'package:tayer/features/review/domain/models/review_model.dart';
import 'package:tayer/features/review/domain/repositories/review_repository_interface.dart';
import 'package:tayer/features/review/domain/services/review_service_interface.dart';

class ReviewService implements ReviewServiceInterface {
  final ReviewRepositoryInterface reviewRepositoryInterface;
  ReviewService({required this.reviewRepositoryInterface});

  @override
  Future<List<ReviewModel>?> getStoreReviewList(String? storeID) async {
    return await reviewRepositoryInterface.getList(storeID: storeID);
  }


  @override
  Future<ResponseModel> submitReview(ReviewBodyModel reviewBody) async {
    return await reviewRepositoryInterface.submitReview(reviewBody);
  }

  @override
  Future<ResponseModel> submitDeliveryManReview(ReviewBodyModel reviewBody) async {
    return await reviewRepositoryInterface.submitDeliveryManReview(reviewBody);
  }


}