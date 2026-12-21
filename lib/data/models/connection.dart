import 'package:kuebiko_client/kuebiko_client.dart' as api;

/// `mysql` or `redis` of the setup and the settings.
class Connection {
  Connection({
    this.host = '',
    required this.port,
    this.database = '',
    this.username = '',
    this.password = '',
    this.fromEnvironment = false,
  });

  factory Connection.mysql() => Connection(port: 3306, database: 'kuebiko', username: 'kuebiko');

  factory Connection.redis() => Connection(port: 6379, database: '0');

  factory Connection.fromJson(Map json) => Connection(
    host: json['host']?.toString() ?? '',
    port: int.tryParse('${json['port']}') ?? 0,
    database: json['database']?.toString() ?? '',
    username: json['username']?.toString() ?? '',
    password: json['password']?.toString() ?? '',
    fromEnvironment: json['source'] == 'environment',
  );

  String host;
  int port;
  String database;
  String username;
  String password;

  /// The server was started with it, so it cannot be changed through the API.
  final bool fromEnvironment;

  api.MysqlConfig? toMysql() => fromEnvironment
      ? null
      : api.MysqlConfig(host: host, port: port, username: username, password: password, database: database);

  api.RedisConfig? toRedis() => fromEnvironment
      ? null
      : api.RedisConfig(host: host, port: port, password: password, database: int.tryParse(database) ?? 0);
}
