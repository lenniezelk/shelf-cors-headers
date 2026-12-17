// ignore_for_file: constant_identifier_names
import 'package:shelf/shelf.dart';

const ACCESS_CONTROL_ALLOW_ORIGIN = 'Access-Control-Allow-Origin';
const ACCESS_CONTROL_EXPOSE_HEADERS = 'Access-Control-Expose-Headers';
const ACCESS_CONTROL_ALLOW_CREDENTIALS = 'Access-Control-Allow-Credentials';
const ACCESS_CONTROL_ALLOW_HEADERS = 'Access-Control-Allow-Headers';
const ACCESS_CONTROL_ALLOW_METHODS = 'Access-Control-Allow-Methods';
const ACCESS_CONTROL_MAX_AGE = 'Access-Control-Max-Age';
const VARY = 'Vary';

const ORIGIN = 'origin';

const _defaultHeadersList = [
  'accept',
  'accept-encoding',
  'authorization',
  'content-type',
  'dnt',
  'origin',
  'user-agent',
];

const _defaultMethodsList = [
  'DELETE',
  'GET',
  'OPTIONS',
  'PATCH',
  'POST',
  'PUT'
];

final Map<String, String> _defaultHeaders = {
  ACCESS_CONTROL_EXPOSE_HEADERS: '',
  ACCESS_CONTROL_ALLOW_HEADERS: _defaultHeadersList.join(','),
  ACCESS_CONTROL_ALLOW_METHODS: _defaultMethodsList.join(','),
  ACCESS_CONTROL_MAX_AGE: '86400',
};

final _defaultHeadersAll =
    _defaultHeaders.map((key, value) => MapEntry(key, [value]));

typedef OriginChecker = bool Function(String origin);

bool originAllowAll(String origin) => true;

OriginChecker originOneOf(List<String> origins) =>
    (origin) => origins.contains(origin);

String? _findHeader(Map<String, String>? headers, String name) {
  if (headers == null) return null;
  final lowerName = name.toLowerCase();
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == lowerName) {
      return entry.value;
    }
  }
  return null;
}

void _addVaryOrigin(Map<String, List<String>> headers) {
  final varyKeys =
      headers.keys.where((k) => k.toLowerCase() == 'vary').toList();
  if (varyKeys.isEmpty) {
    headers[VARY] = ['Origin'];
    return;
  }

  final merged = <String>[];
  for (final key in varyKeys) {
    merged.addAll(headers.remove(key)!);
  }

  final alreadyHasOrigin = merged.any(
    (value) => value
        .split(',')
        .map((part) => part.trim().toLowerCase())
        .contains('origin'),
  );
  if (!alreadyHasOrigin) {
    merged.add('Origin');
  }
  headers[VARY] = merged;
}

Middleware corsHeaders({
  Map<String, String>? headers,
  OriginChecker originChecker = originAllowAll,
}) {
  final userAllowOrigin = _findHeader(headers, ACCESS_CONTROL_ALLOW_ORIGIN);
  final userAllowCredentials =
      _findHeader(headers, ACCESS_CONTROL_ALLOW_CREDENTIALS);
  final allowCredentials =
      userAllowCredentials?.trim().toLowerCase() == 'true';

  if (allowCredentials) {
    if (userAllowOrigin == '*') {
      throw ArgumentError(
        'Access-Control-Allow-Credentials cannot be "true" when '
        'Access-Control-Allow-Origin is "*". '
        'Specify an explicit origin or use an originChecker such as '
        'originOneOf([...]).',
      );
    }
    if (userAllowOrigin == null && originChecker == originAllowAll) {
      throw ArgumentError(
        'Access-Control-Allow-Credentials cannot be "true" with the default '
        'originAllowAll checker. Provide an explicit originChecker '
        '(e.g. originOneOf([...])) or a specific Access-Control-Allow-Origin.',
      );
    }
  }

  final headersAll = headers?.map((key, value) => MapEntry(key, [value]));

  return (Handler handler) {
    return (Request request) async {
      final origin = request.headers[ORIGIN];

      if (origin == null || !originChecker(origin)) {
        return handler(request);
      }

      final mergedHeaders = <String, List<String>>{
        ..._defaultHeadersAll,
        ...?headersAll,
      };

      mergedHeaders.removeWhere(
        (key, _) =>
            key.toLowerCase() == ACCESS_CONTROL_ALLOW_ORIGIN.toLowerCase(),
      );

      final bool shouldVaryOrigin;
      if (userAllowOrigin != null) {
        mergedHeaders[ACCESS_CONTROL_ALLOW_ORIGIN] = [userAllowOrigin];
        shouldVaryOrigin =
            userAllowOrigin != '*' || originChecker != originAllowAll;
      } else if (originChecker == originAllowAll) {
        mergedHeaders[ACCESS_CONTROL_ALLOW_ORIGIN] = ['*'];
        shouldVaryOrigin = false;
      } else {
        mergedHeaders[ACCESS_CONTROL_ALLOW_ORIGIN] = [origin];
        shouldVaryOrigin = true;
      }

      if (request.method == 'OPTIONS') {
        if (shouldVaryOrigin) {
          _addVaryOrigin(mergedHeaders);
        }
        return Response.ok(null, headers: mergedHeaders);
      }

      final response = await handler(request);

      final responseHeaders = <String, List<String>>{
        ...mergedHeaders,
        ...response.headersAll,
      };
      if (shouldVaryOrigin) {
        _addVaryOrigin(responseHeaders);
      }

      return response.change(headers: responseHeaders);
    };
  };
}
