import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart';

import '../../services/client.dart';
import '../../vendors/tiger-translations/model/client.dart';
import '../../widget/base_scaffold.dart';
import '../../widget/series/series_cover.dart';
import 'detail.dart';

class SeriesOverviewPage extends StatelessWidget {
  static const route = '/series';

  const SeriesOverviewPage({super.key});

  Future<List<Series>> _loadSeries() {
    ClientService service = ClientService.service;
    // clients without library support (e.g. tiger translations) provide series directly
    Library? library = service.selectedLibrary;
    if (library != null && service.clientHasFeature(ClientFeature.libraries)) {
      return library.series();
    }
    Client client = service.selectedClient!;
    if (client is TigerTranslationsClient && service.clientHasFeature(ClientFeature.seriesCache)) {
      return _loadCachedSeries(client.cacheController.seriesCache);
    }
    return client.getAllSeries();
  }

  /// reuses the cached series objects, so their already loaded books and covers are kept
  Future<List<Series>> _loadCachedSeries(SeriesCache cache) async {
    await cache.update();
    List<Series> series = [...cache.getAll()];
    series.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return series;
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      FutureBuilder<List<Series>>(
        future: _loadSeries(),
        builder: (BuildContext context, AsyncSnapshot<List<Series>> snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator(color: Theme.of(context).shadowColor));
          }
          if (snapshot.hasError) {
            return Text(snapshot.error.toString());
          }
          List<Series> series = snapshot.data!;
          return GridView.builder(
            itemCount: series.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.65,
            ),
            itemBuilder: (BuildContext context, int index) => Container(
              margin: EdgeInsets.all(4),
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).pushNamed(
                    SeriesViewPage.route,
                    arguments: series[index]
                  );
                },
                child: Column(
                  children: [
                    SeriesCover(series: series[index]),
                    SizedBox(height: 4),
                    Text(
                      series[index].name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
