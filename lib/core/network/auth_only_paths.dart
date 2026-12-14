/// Endpoints that authenticate via the backend's `refresh_token` cookie,
/// never the in-memory access token: `login` has no session yet, `refresh`
/// and `logout` are cookie-based.
///
/// Shared by two interceptors that each need this exact set for a
/// different reason:
/// - `AuthInterceptor` must never attach an expired Bearer token here. The
///   backend's `JwtAuthenticationFilter` rejects any request carrying an
///   expired one before its own public-route check ever runs - which would
///   otherwise 401 the very call meant to recover from an expired token.
/// - `TokenRefreshInterceptor` must never attempt a refresh-then-retry on
///   these paths: a 401 on `login` means bad credentials (not an expired
///   token), retrying `refresh` on its own 401 would recurse forever, and
///   `logout`'s 401 isn't worth recovering - the local session is already
///   being torn down by the caller.
const authOnlyPaths = {
  '/api/v1/auth/login',
  '/api/v1/auth/refresh',
  '/api/v1/auth/logout',
};
