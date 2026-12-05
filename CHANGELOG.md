# Changelog

## [1.3.0](https://github.com/bbesaut/giftCardFrontend/compare/v1.2.0...v1.3.0) (2026-12-05)


### Features

* build the home nav bar from the user badge and logout button ([d0f1973](https://github.com/bbesaut/giftCardFrontend/commit/d0f1973944c944d57899200c5a0531208b493958))
* exchange the refresh-token cookie for a new access token ([b31fdaf](https://github.com/bbesaut/giftCardFrontend/commit/b31fdaf886ef21ea6014ecde5aadf65ca5359d0c))
* extract AppTheme to centralize colors and app bar style ([1a167dc](https://github.com/bbesaut/giftCardFrontend/commit/1a167dc6f4498cfb200a6705fe766cfa4bcebbfe))
* keep mobile/desktop users logged in across app restarts ([1f66654](https://github.com/bbesaut/giftCardFrontend/commit/1f666546b26eaa63bf63b0972f2336832e140023))
* persist the refresh_token cookie securely on mobile/desktop ([7e56ff9](https://github.com/bbesaut/giftCardFrontend/commit/7e56ff9263769313af4742012606664f7cac4965))
* restyle CurrentUserSummary as a compact app-bar badge ([848eaa2](https://github.com/bbesaut/giftCardFrontend/commit/848eaa29a66d2fb335cf7129d0c8dcd2eeccef61))
* silently restore the session on app boot ([d09bcb5](https://github.com/bbesaut/giftCardFrontend/commit/d09bcb590275d35e41df6571f6a286f86153563d))
* silently restore the session on page reload via the refresh-token cookie ([81e3976](https://github.com/bbesaut/giftCardFrontend/commit/81e3976fcb3efd258b52479de6af2d0da4098638))


### Bug Fixes

* install libsecret-1-dev for Linux builds in every workflow ([bf16eea](https://github.com/bbesaut/giftCardFrontend/commit/bf16eeab7b6da45cdd3b4e07b15a9a65185e5835))
* install libsecret-1-dev for Linux builds in every workflow ([0e94f85](https://github.com/bbesaut/giftCardFrontend/commit/0e94f853f3a15faefbfafbd732d7b4b4c5aba456))
* make pre-push hook silent on success ([fd3ea2b](https://github.com/bbesaut/giftCardFrontend/commit/fd3ea2bb026b0cbeb7346c236c60d9d88407e8f4))
* make pre-push hook silent on success ([c89e13d](https://github.com/bbesaut/giftCardFrontend/commit/c89e13d696cde226fea5101502517e334a003b7e))

## [1.2.0](https://github.com/bbesaut/giftCardFrontend/compare/v1.1.0...v1.2.0) (2026-12-04)


### Features

* track the logged-in user's session after login ([6ffdd1c](https://github.com/bbesaut/giftCardFrontend/commit/6ffdd1cd453cf3e46c0304f60dd3aaa295c6d9cf))


### Bug Fixes

* navigate back to LoginPage when logging out ([9974666](https://github.com/bbesaut/giftCardFrontend/commit/997466629393f0648ee1bb707346df31765caceb))

## [1.1.0](https://github.com/bbesaut/giftCardFrontend/compare/v1.0.0...v1.1.0) (2026-12-01)


### Features

* add dependencies for the login feature ([c735035](https://github.com/bbesaut/giftCardFrontend/commit/c73503529fce5715c8cbe64f43ea82bb7e5058ea))
* add Linux Debian package ([fac115a](https://github.com/bbesaut/giftCardFrontend/commit/fac115a6bdc146bb1552fafbf4a72b54a2b34300))
* add login ([ad34e47](https://github.com/bbesaut/giftCardFrontend/commit/ad34e4712a8fb242e050570cb0d42b20cacf0671))
* add macOS disk image and Linux Debian package installers ([11412e6](https://github.com/bbesaut/giftCardFrontend/commit/11412e68fd38a0d1b45fc52a28dbad2262313dab))
* add macOS disk image installer ([b3cf76d](https://github.com/bbesaut/giftCardFrontend/commit/b3cf76dfa7df12bf1ed733b5c23cb4ad34f8b9fb))
* add shared network and error foundations ([ac89993](https://github.com/bbesaut/giftCardFrontend/commit/ac899933402e477de1a542cab20c6433f9724768))
* add the login feature (domain, data, presentation) ([0f17992](https://github.com/bbesaut/giftCardFrontend/commit/0f179921c40d143f9b604f8bee88a4aec7dfaa2a))
* add Windows installer (Inno Setup) ([08555a2](https://github.com/bbesaut/giftCardFrontend/commit/08555a2411b64e8b430c86e85b8ec6d9a56f250f))
* add Windows installer with Inno Setup ([35aca8d](https://github.com/bbesaut/giftCardFrontend/commit/35aca8d856053789112e3a6badebe4937d218293))
* wire login as the app's entry point ([3fcd367](https://github.com/bbesaut/giftCardFrontend/commit/3fcd3674023bc041d4ddbdefb69e3ebf855a8f29))


### Bug Fixes

* exclude installer scripts and main.dart from the Sonar coverage … ([75a9287](https://github.com/bbesaut/giftCardFrontend/commit/75a9287b69079b45ae89065e887db72b16dfb780))
* exclude installer scripts and main.dart from the Sonar coverage gate ([da8e1b5](https://github.com/bbesaut/giftCardFrontend/commit/da8e1b5774604f9db0287ce3ba57b7a284023a15))
* grant the Android app the INTERNET permission in release builds ([bf72130](https://github.com/bbesaut/giftCardFrontend/commit/bf721305ed45adff3b660e5b194cda8c5f6632dc))
* grant the Android app the INTERNET permission in release builds ([ba35e75](https://github.com/bbesaut/giftCardFrontend/commit/ba35e75aa4b861063eeb4f658db7204e55cca478))
* surface the real hdiutil error in the macOS dmg smoke test ([3b1597a](https://github.com/bbesaut/giftCardFrontend/commit/3b1597adc85ac14d7f677141343b878d26235e19))
* surface the real hdiutil error in the macOS dmg smoke test ([52fd766](https://github.com/bbesaut/giftCardFrontend/commit/52fd76664652992d31d0b3e98dcd996fc351bcfc))
* use a valid version number for the staging .deb package ([c0642a7](https://github.com/bbesaut/giftCardFrontend/commit/c0642a7e996c9a273a36b7b1bad9b8998312dfcc))
* use a valid version number for the staging .deb package ([15177c8](https://github.com/bbesaut/giftCardFrontend/commit/15177c806640fd3333baed53985b6ed5b866d100))

## 1.0.0 (2026-10-18)


### Features

* add AppConfig and JSON config files ([440409a](https://github.com/bbesaut/giftCardFrontend/commit/440409a7cd2a7e458105d421f09c5722cf162c6b))
* add production Docker image ([dc9f118](https://github.com/bbesaut/giftCardFrontend/commit/dc9f1188478589263854abdd012a47583b998934))
* add production Docker image and CI smoke test ([e9afbb3](https://github.com/bbesaut/giftCardFrontend/commit/e9afbb33ab1fd99c40269b184099337c5e826e5c))
* home page showing the app title ([4fac5ac](https://github.com/bbesaut/giftCardFrontend/commit/4fac5acdd780297de667ec622d014af0425a0c47))


### Bug Fixes

* make Flutter install work on sandboxed builders ([2cc6e75](https://github.com/bbesaut/giftCardFrontend/commit/2cc6e759b97ba21cbaa391854c0cfb80e4768d10))
* make Flutter install work on sandboxed builders ([c2f8a03](https://github.com/bbesaut/giftCardFrontend/commit/c2f8a0362d66e001ffca6c1fafe4018dbb230cac))
* target main and update pubspec as generic file in release-please ([6d9b667](https://github.com/bbesaut/giftCardFrontend/commit/6d9b667237263cac147d30733163ad6a89c10ad2))
* target main and update pubspec as generic file in release-please ([d96bb11](https://github.com/bbesaut/giftCardFrontend/commit/d96bb11db60da8efc3719fe6c34c8b745d651217))
