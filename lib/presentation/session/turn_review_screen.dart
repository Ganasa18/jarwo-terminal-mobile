import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_review_list.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';

/// What one turn changed, over the whole phone.
@RoutePage()
class TurnReviewScreen extends StatelessWidget {
  const TurnReviewScreen({super.key, required this.turn});
  final ReviewTurn turn;

  @override
  Widget build(BuildContext context) =>
      TurnReviewList(turn: turn, key: ValueKey(turn.key));
}
