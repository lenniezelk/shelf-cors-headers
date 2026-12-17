# CORS headers middleware for Shelf

A Shelf middleware to add [CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/CORS) headers to shelf responses.

## Features

- Handles preflight (`OPTIONS`) requests.
- Safe-by-default: sends `Access-Control-Allow-Origin: *` and omits `Access-Control-Allow-Credentials` unless explicitly opted in with an allowed origin.
- Allows override of default headers.
- Allows user to provide their own origin checker function.

## Usage

A simple usage example for public (unauthenticated) APIs:

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';

void main() async {
  var handler = const Pipeline()
      // Defaults to Access-Control-Allow-Origin: * without credentials.
      .addMiddleware(corsHeaders())
      .addHandler(_requestHandler);

  await serve(handler, 'localhost', 8080);
}

Response _requestHandler(Request request) {
  return Response.ok('Request for "${request.url}"');
}
```

### Credentialed / Authenticated Requests

> **Security note:** Never combine `Access-Control-Allow-Credentials: true` with `originAllowAll` or `Access-Control-Allow-Origin: *`. `corsHeaders()` omits `Access-Control-Allow-Credentials` by default and throws an `ArgumentError` if credentials are enabled without an explicit `originChecker` or specific `Access-Control-Allow-Origin`.

To allow cross-origin requests with cookies or credentials, provide an explicit origin allowlist using `originOneOf` (or a custom `originChecker`) and opt into `ACCESS_CONTROL_ALLOW_CREDENTIALS`:

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';

void main() async {
  var handler = const Pipeline()
      .addMiddleware(corsHeaders(
        originChecker: originOneOf([
          'https://app.example.com',
          'https://admin.example.com',
        ]),
        headers: {
          ACCESS_CONTROL_ALLOW_CREDENTIALS: 'true',
        },
      ))
      .addHandler(_requestHandler);

  await serve(handler, 'localhost', 8080);
}

Response _requestHandler(Request request) {
  return Response.ok('Request for "${request.url}"');
}
```

### Override Headers

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';

void main() async {
  // optionally override default headers
  final overrideHeaders = {
    ACCESS_CONTROL_ALLOW_ORIGIN: 'https://example.com',
    'Content-Type': 'application/json;charset=utf-8'
  };

  var handler = const Pipeline()
      // Just add corsHeaders() middleware and pass your header overrides.
      .addMiddleware(corsHeaders(headers: overrideHeaders))
      .addHandler(_requestHandler);

  await serve(handler, 'localhost', 8080);
}

Response _requestHandler(Request request) {
  return Response.ok('Request for "${request.url}"');
}
```

### Custom origin checker

Your origin checker function receives the request `Origin` header value and returns `true` if the origin should be allowed. Prefer an explicit allowlist rather than a denylist:

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';

// define our origin checker
bool allowExampleSubdomains(String origin) {
  final uri = Uri.tryParse(origin);
  return uri != null &&
      uri.scheme == 'https' &&
      (uri.host == 'example.com' || uri.host.endsWith('.example.com'));
}

void main() async {
  final overrideHeaders = {
    'Content-Type': 'application/json;charset=utf-8'
  };

  var handler = const Pipeline()
      .addMiddleware(corsHeaders(
        headers: overrideHeaders,
        originChecker: allowExampleSubdomains,
      ))
      .addHandler(_requestHandler);

  await serve(handler, 'localhost', 8080);
}

Response _requestHandler(Request request) {
  return Response.ok('Request for "${request.url}"');
}
```

You can also use the inbuilt `originOneOf` which takes a list of allowed origins:

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';

final listChecker = originOneOf(['https://example.com', 'https://dart.dev']);

void main() async {
  final overrideHeaders = {
    'Content-Type': 'application/json;charset=utf-8'
  };

  var handler = const Pipeline()
      .addMiddleware(corsHeaders(
        headers: overrideHeaders,
        originChecker: listChecker,
      ))
      .addHandler(_requestHandler);

  await serve(handler, 'localhost', 8080);
}

Response _requestHandler(Request request) {
  return Response.ok('Request for "${request.url}"');
}
```
