import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/player/player_screen.dart';
import '../screens/title/title_detail_screen.dart';

Future<void> openTitle(BuildContext context, TitleCard card, {String? heroTag}) {
  return Navigator.of(context).push(PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 450),
    reverseTransitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => TitleDetailScreen(card: card, heroTag: heroTag),
    transitionsBuilder: (_, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
  ));
}

Future<void> openPlayer(
  BuildContext context,
  TitleCard card, {
  int season = 1,
  int episode = 1,
  String? episodeTitle,
}) {
  return Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => PlayerScreen(card: card, season: season, episode: episode, episodeTitle: episodeTitle),
  ));
}

Future<void> openTrailer(BuildContext context, String youtubeKey, String title) {
  return Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => PlayerScreen.trailer(youtubeKey: youtubeKey, title: title),
  ));
}
