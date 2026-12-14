# Changelog

## [1.4.0](https://github.com/bbesaut/giftCardFrontend/compare/v1.3.0...v1.4.0) (2026-12-14)


### Features

* add gift cards data layer ([7e4683d](https://github.com/bbesaut/giftCardFrontend/commit/7e4683d22b8cebe7bf5db672c485a8386946058d))
* add gift cards domain layer ([fc3d157](https://github.com/bbesaut/giftCardFrontend/commit/fc3d15766841c35d9ac9a08366bcd0c26834d22d))
* add gift cards list screen with pagination and a persistent nav bar ([2fed023](https://github.com/bbesaut/giftCardFrontend/commit/2fed02317b5873bb2d28ac8e94686e147b1b0c5f))
* add gift cards presentation cubit ([625a8b5](https://github.com/bbesaut/giftCardFrontend/commit/625a8b522515c14c71c1aa3b43a5b79843dc0390))
* add Linux window and menu icon per environment ([365f377](https://github.com/bbesaut/giftCardFrontend/commit/365f377540bf6e7629aecaa5a53bfcb2e16f0f49))
* add per-environment Environment config with tests ([0727e99](https://github.com/bbesaut/giftCardFrontend/commit/0727e993b66f3129b3ab1aa0526b54be1ed97d49))
* add search and filter controls to the gift cards list ([0a4309e](https://github.com/bbesaut/giftCardFrontend/commit/0a4309e2e334d37813c3b6db80e3e972611eeb84))
* add teamwork-ui, a local web chat that drives Claude Code ([64508c6](https://github.com/bbesaut/giftCardFrontend/commit/64508c61d35dbbef2a9a070cbabcbd869158db8e))
* add visual HTML dashboard to the teamwork workflow ([7456f90](https://github.com/bbesaut/giftCardFrontend/commit/7456f90924973a2b094a277254633690cf105f59))
* add visual HTML dashboard to the teamwork workflow ([f5d045f](https://github.com/bbesaut/giftCardFrontend/commit/f5d045fe5493447b67252d8d483908a3278a0a67))
* center app bar nav buttons and replace title with Home button ([4e60732](https://github.com/bbesaut/giftCardFrontend/commit/4e6073235f0478b20a84d6eb3db12c429fbcdb99))
* collapse nav bar into a dropdown menu on narrow screens ([0438c62](https://github.com/bbesaut/giftCardFrontend/commit/0438c6259359a11cac433d3faab719ac398f6b8e))
* drop the code column, add created date, restyle gift card dates ([6ee2b52](https://github.com/bbesaut/giftCardFrontend/commit/6ee2b523943168e9c4a9d4a2b4333d683a6c380b))
* generate per-environment app icons via flutter_launcher_icons ([efeedf5](https://github.com/bbesaut/giftCardFrontend/commit/efeedf5157e59475d63b2cca292c0c41ca04c401))
* gift cards cubit owns page and filter ([bbd290f](https://github.com/bbesaut/giftCardFrontend/commit/bbd290f1b9140fa0d46946feda2284d9d78a2254))
* redesign nav bar and gift card list item ([4f97a8f](https://github.com/bbesaut/giftCardFrontend/commit/4f97a8fca5bc2de352fe18c1280df725d262c334))
* refresh the access token transparently on 401 instead of logging out ([5a15906](https://github.com/bbesaut/giftCardFrontend/commit/5a159067ceb254f3fe110aa351dc374af80e1898))
* richer, link-aware teamwork dashboard template ([b9741b8](https://github.com/bbesaut/giftCardFrontend/commit/b9741b8b3ad70ee22bb361fe62d500da3ebef1da))
* richer, link-aware teamwork dashboard template ([a468833](https://github.com/bbesaut/giftCardFrontend/commit/a468833bf442724542564e839aea1ef45730b822))
* run /teamwork in a local web chat (teamwork-ui) ([85b87b1](https://github.com/bbesaut/giftCardFrontend/commit/85b87b1fa34f0edbb5e834201e724c8ac256bc20))
* run /teamwork in teamwork-ui and drop the old dashboard ([163979b](https://github.com/bbesaut/giftCardFrontend/commit/163979b67f0553cb81216ee347e01632b192282e))
* search and filter gift cards ([9128493](https://github.com/bbesaut/giftCardFrontend/commit/91284930e5f3119209875befc25691697c3ebee4))
* send gift card filters to the backend and read totalElements ([6680056](https://github.com/bbesaut/giftCardFrontend/commit/668005688c95f74eed8e8708f3725fa8626d49b4))
* type the creation dates instead of picking a range ([5236f0a](https://github.com/bbesaut/giftCardFrontend/commit/5236f0a7eea254f0c8b60174cff027f0ab131997))
* VS Code-dark palette, role labels, single-emoji chef avatar, no user avatar ([162a3c8](https://github.com/bbesaut/giftCardFrontend/commit/162a3c8d1db998ec95130df5335441dfa1ac6bbe))


### Bug Fixes

* address review findings and regenerate icons before local runs ([93b11e1](https://github.com/bbesaut/giftCardFrontend/commit/93b11e1548e92ef54937cdb28ca944090161f935))
* Clear empties the search field and keep a visible label ([90b8dc7](https://github.com/bbesaut/giftCardFrontend/commit/90b8dc77de116e0055aa62473a8dcf61107e744c))
* create missing icon output directories on a fresh checkout ([f14d4ec](https://github.com/bbesaut/giftCardFrontend/commit/f14d4ec1a4cb77928f6c9a9e32781153dad83e77))
* date filter always sends what the fields show ([6bf83c0](https://github.com/bbesaut/giftCardFrontend/commit/6bf83c0107733efc3f92a82cfeebf0f9a8d3343b))
* pin the nav dropdown flush to the screen edge and style it ([69e6f73](https://github.com/bbesaut/giftCardFrontend/commit/69e6f73748f9471ca16bc32f0d5d21fd1ea03771))
* retry hdiutil attach on transient CI failure ([12f84bb](https://github.com/bbesaut/giftCardFrontend/commit/12f84bb34a276dbed230f85863b762784c72bb8c))
* retry hdiutil attach on transient CI failure ([1154b5c](https://github.com/bbesaut/giftCardFrontend/commit/1154b5c0841e4c3ea42ba47a05880d3301f4e999))
* translate teamwork agent personas and command to English ([3b43f78](https://github.com/bbesaut/giftCardFrontend/commit/3b43f781bdaf09db113bb80ebde5ba4d5ae86c8d))
* use web-only icon config for the Docker web image ([aee04b2](https://github.com/bbesaut/giftCardFrontend/commit/aee04b260b3058f80ba83ea2fad27957b65ec6af))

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
