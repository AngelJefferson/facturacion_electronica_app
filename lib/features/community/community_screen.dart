// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'news_tab.dart';
import 'videos_tab.dart';
import 'forum_tab.dart';
import 'rates_tab.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Comunidad'),
          bottom: const TabBar(isScrollable: true, tabs: [
            Tab(icon: Icon(Icons.newspaper), text: 'Noticias'),
            Tab(icon: Icon(Icons.play_circle_outline), text: 'Videos'),
            Tab(icon: Icon(Icons.forum_outlined), text: 'Foro'),
            Tab(icon: Icon(Icons.currency_exchange), text: 'Tasas'),
          ]),
        ),
        body: const TabBarView(children: [NewsTab(), VideosTab(), ForumTab(), RatesTab()]),
      ),
    );
  }
}
