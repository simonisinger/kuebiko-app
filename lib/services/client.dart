import 'dart:convert';

import 'package:event/event.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:version/version.dart';

import '../../vendors/j-novel-club/http_client.dart';
import '../../vendors/j-novel-club/model/client.dart';
import '../../vendors/tiger-translations/model/client.dart';
import '../../cache/storage.dart';
import '../../data/browser.dart';
import 'storage/storage.dart';
import '../../vendors/local/model/client.dart';

enum ClientFeature {
  deleteOnServer,
  downloadEbooks,
  userManagement,
  serverSettings,
  series,
  uploadEbooks,
  libraries,
  progressCache,
  librariesCache,
  ebooksCache,
  seriesCache,
  ebookMetadataCache
}

Event clientsLoaded = Event();
class ClientService {
  static ClientService service = ClientService();
  final Map<String, Client> _clients = {};
  Client? selectedClient;
  Library? selectedLibrary;

  /// Completes once the stored clients are loaded.
  late final Future<void> ready = _initClients();

  ClientService() {
    ready;
  }

  final Map<Type, Set<Enum>> featureSet = {
    KuebikoClient: {
      ClientFeature.deleteOnServer,
      ClientFeature.downloadEbooks,
      ClientFeature.serverSettings,
      ClientFeature.series,
      ClientFeature.uploadEbooks,
      ClientFeature.libraries,
      ClientFeature.progressCache,
      ClientFeature.librariesCache,
      ClientFeature.ebooksCache,
      ClientFeature.seriesCache,
      ClientFeature.userManagement
    },
    LocalClient: {
      ClientFeature.series,
      ClientFeature.uploadEbooks,
      ClientFeature.libraries,
      ClientFeature.progressCache,
    },
    JNovelClubClient: {
      ClientFeature.series,
      ClientFeature.progressCache,
      ClientFeature.seriesCache,
      ClientFeature.ebooksCache
    },
    TigerTranslationsClient: {
      ClientFeature.series,
      ClientFeature.progressCache,
      ClientFeature.seriesCache
    }
  };

  final String _clientIndexKey = 'localNames';

  bool clientHasFeature(ClientFeature feature)
    => featureSet[_typeOf(selectedClient!)]!.contains(feature);

  static Type _typeOf(Client client) => client is KuebikoClient ? KuebikoClient : client.runtimeType;

  /// The stored name of a kind of client. Names of classes are shortened in a web build.
  static String _nameOf(Client client) => switch (client) {
    KuebikoClient() => 'KuebikoClient',
    LocalClient() => 'LocalClient',
    JNovelClubClient() => 'JNovelClubClient',
    TigerTranslationsClient() => 'TigerTranslationsClient',
    _ => throw ArgumentError('unknown client')
  };

  Future<List<String>> _loadLocalNames() async {
    String? rawHostsJson = await storage.read(key: _clientIndexKey);
    if (rawHostsJson == null) {
      rawHostsJson = jsonEncode([]);
      await storage.write(key: _clientIndexKey, value: rawHostsJson);
    }
    List<String> jsonHosts = jsonDecode(rawHostsJson).cast<String>();
    return jsonHosts;
  }

  Future<void> _saveLocalNames() async {
    await storage.write(key: _clientIndexKey, value: jsonEncode(_clients.keys.toList()));
  }

  Future<bool> addLocalClient(String name) async {
    return await addClient(LocalClient(name), name);
  }

  Future<bool> addKuebikoClient(Uri hostAddress, String deviceName, String username, String password, String localName, {String? userAgent}) async {
    KuebikoClient newClient = await KuebikoClient.login(
        KuebikoConfig(
            appName: 'Official Kuebiko App',
            appVersion: Version(1, 0, 0),
            baseUrl: hostAddress,
            deviceName: deviceName,
            userAgent: userAgent
        ),
        username,
        password
    );

    await addClient(newClient, localName);
    return true;
  }

  Future<bool> addJNovelClubClient() async {
    return true;
  }

  Future<bool> addTigerTranslationsClient(String localName) async {
    return await addClient(TigerTranslationsClient(), localName);
  }

  String _getClientKey(String localName) => 'clients.$localName'; 

  Future<bool> addClient(Client client, String localName) async {
    if (_clients.keys.contains(localName)) {
      throw Exception('clientname already used');
    }

    await StorageService.service.files.createFolder(localName);

    Map<String, dynamic> data = _getClientSpecificData(client);
    data['type'] = _nameOf(client);

    _clients.addAll({localName: client});
    await _saveLocalNames();

    await storage.write(key: _getClientKey(localName), value: jsonEncode(data));
    return true;
  }
  
  Map<String, dynamic> _getClientSpecificData(Client client) {
    Map<String, dynamic> data = {};
    
    switch (client) {
      case KuebikoClient kuebikoClient:
        KuebikoConfig config = kuebikoClient.getConfig();
        data = {
          'apiKey': config.apiKey,
          'deviceName': config.deviceName,
          'host': config.baseUrl.toString()
        };
      case JNovelClubClient jNovelClubClient:
        data = {
          'token': jNovelClubClient.token
        };
    }
    
    return data;
  }

   Future<bool> removeClient(String localName) async {
    _clients.remove(localName);
    await _saveLocalNames();
    await storage.delete(key: _getClientKey(localName));
    return true;
  }

  String? getCurrentLocalName() {
    for (String localName in _clients.keys) {
      if (_clients[localName] == selectedClient) {
        return localName;
      }
    }
    return null;
  }

  Future<void> _initClients() async {
    List localNames = await _loadLocalNames();
    Map<String, Client> configMap = {};
    for (String localName in localNames) {
      String? configStringRaw = await storage.read(key: _getClientKey(localName));
      if (configStringRaw == null) {
        continue;
      }
      Map configRaw = jsonDecode(configStringRaw);
      try {
        switch(configRaw['type']) {
          case 'KuebikoClient':
            configMap[localName] = KuebikoClient(
                KuebikoConfig(
                    appName: 'Official Kuebiko App',
                    appVersion: Version(1, 0, 0),
                    baseUrl: Uri.parse(configRaw['host']),
                    deviceName: configRaw['deviceName'],
                    apiKey: configRaw['apiKey'],
                    userAgent: browserUserAgent()
                )
            );
          case 'LocalClient':
            configMap[localName] = LocalClient(localName);
          case 'JNovelClubClient':
            configMap[localName] = JNovelClubClient(JNovelClubHttpClient.fromToken(configRaw['token'], localName));
          case 'TigerTranslationsClient':
            configMap[localName] = TigerTranslationsClient();
        }
      } catch(exception){
        // do nothing
      }
    }
    // ensure that the map is empty
    _clients.clear();
    _clients.addAll(configMap);
    clientsLoaded.broadcast();
  }

  Map<String, Client> get clients => _clients;
}