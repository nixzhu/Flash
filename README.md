[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fnixzhu%2FFlash%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/nixzhu/Flash)
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fnixzhu%2FFlash%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/nixzhu/Flash)

# Flash

Flash is an HTTP client for Swift. Build a request, send it with `async`/`await`, and read the response. Middleware can change the request or the response, and a retry policy repeats attempts that fail in transit.

## Features

- `FlashClient` is `Sendable`. `send(_:)` is `async` and uses the `URLSession` you pass in, or `.shared` by default.
- `GET`, `POST`, `PUT`, `PATCH`, and `DELETE`. The methods that send a body encode a JSON object or array.
- Request middleware runs before the transfer. Response middleware runs afterward, in the same order.
- Transport failures that may succeed on another try can be retried with a fixed delay or exponential backoff.

## Installation

Add the package in Xcode with **File > Add Package Dependencies**, or declare it in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/nixzhu/Flash.git", from: "1.0.0"),
]
```

Then depend on the `Flash` product:

```swift
.product(name: "Flash", package: "Flash")
```

## Usage

```swift
import Flash

let client = FlashClient()

let request = FlashRequest.get(
    host: "httpbun.com",
    path: "/get",
    queries: [
        "a": 42,
        "b": "OK",
    ]
)

let response = try await client.send(request)
try response.validate()

struct Output: Decodable {
    let args: [String: String]
}

let output = try JSONDecoder().decode(Output.self, from: response.body)
```

A completed transfer is returned for every status code, including 404 and 500. `validate()` accepts `200..<300`. The body is `Data`.

`POST`, `PUT`, and `PATCH` take a JSON object or array. Nil values at the top level are omitted. When the body is present and `Content-Type` is not already set, Flash adds `application/json`.

```swift
let request = try FlashRequest.post(
    host: "httpbun.com",
    path: "/post",
    jsonBody: [
        "name": "Nix",
        "age": 18,
    ],
    retryPolicy: .standard
)
```

`retryPolicy` covers timeouts, dropped connections, and similar `URLError`s. `.standard` waits 2 seconds, then 4, then 8. Cancellation ends the attempt, and so does an error thrown by middleware.

```swift
struct Authorization: FlashMiddleware {
    func interceptRequest(_ request: FlashRequest) async throws -> FlashRequest {
        var request = request
        request.headerFields.append(
            .init(name: "Authorization", value: "Bearer token")
        )
        return request
    }
}

let client = FlashClient(middlewares: [Authorization()])
```

Create the client with its middleware. In `interceptResponse`, call `retry` when a status is worth another attempt. That call waits for the policy on the request passed to `send`, counts as one retry, and runs the pipeline again.
