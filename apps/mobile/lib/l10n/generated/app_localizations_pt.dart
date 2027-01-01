// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Definições';

  @override
  String get doneLabel => 'Concluído';

  @override
  String get cancelLabel => 'Cancelar';

  @override
  String get saveLabel => 'Guardar';

  @override
  String get backLabel => 'Voltar';

  @override
  String get openLabel => 'Abrir';

  @override
  String get loadLabel => 'Carregar';

  @override
  String get retryLabel => 'Tentar novamente';

  @override
  String get dismissLabel => 'Fechar';

  @override
  String get offLabel => 'Desligado';

  @override
  String get systemDefaultLabel => 'Idioma do sistema';

  @override
  String get groupLabel => 'Grupo';

  @override
  String get rideWithOthersLabel => 'Passeio em grupo';

  @override
  String get joinWithCodeLabel => 'Entrar com código';

  @override
  String get startGroupRideLabel => 'Iniciar passeio em grupo';

  @override
  String get joinRideLabel => 'Entrar no passeio';

  @override
  String get editRouteLabel => 'Editar rota';

  @override
  String get recordRouteLabel => 'Gravar rota';

  @override
  String get trySimulatedRideLabel => 'Testar passeio simulado';

  @override
  String rejoinRideLabel(String code) {
    return 'Regressar ao passeio $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Abrir rota planeada';

  @override
  String get viewRideAndExportsLabel => 'Ver passeio e exportar';

  @override
  String get shareRideDiagnosticsLabel => 'Partilhar diagnóstico';

  @override
  String get retryRestoreLabel => 'Tentar restaurar novamente';

  @override
  String get keepCodeForNextTime => 'Guardar este código para a próxima vez';

  @override
  String get forgetSavedCode => 'Esquecer código guardado';

  @override
  String get updateAppLabel => 'Atualizar Tail End Charlie';

  @override
  String get tryAgainLabel => 'Tentar novamente';

  @override
  String get scanInvitationTooltip => 'Ler código de convite';

  @override
  String get pasteRideCodeTooltip => 'Colar código do passeio';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Reportar';

  @override
  String get tellGroupLabel => 'Ao grupo';

  @override
  String get leaveLabel => 'Sair';

  @override
  String get rainLockLabel => 'Bloqueio chuva';

  @override
  String get followMeLabel => 'Centrar';

  @override
  String get settingsSectionYou => 'Perfil';

  @override
  String get setUpRiderProfile => 'Configurar perfil de motociclista';

  @override
  String get settingsSectionLanguage => 'Idioma';

  @override
  String get languagePickerTitle => 'Idioma da aplicação';

  @override
  String get languageSearchHint => 'Procurar idiomas';

  @override
  String get languageSystemSubtitle => 'Segue o idioma do telemóvel';

  @override
  String get settingsSectionRidingScreen => 'Ecrã de condução';

  @override
  String get ridingDisplaySizeLabel => 'Tamanho em andamento';

  @override
  String get ridingDisplaySizeNote => 'Setas, indicações e distâncias maiores.';

  @override
  String get showMappedSpeedLimit => 'Mostrar limite de velocidade';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limites do mapa em unidades locais. Os sinais da estrada prevalecem sempre.';

  @override
  String get zoomMapWithSpeed => 'Ajustar zoom com a velocidade';

  @override
  String get showRouteTimeAndDistance => 'Mostrar tempo e distância';

  @override
  String get showGroupMiniMap => 'Mostrar minimapa do grupo';

  @override
  String get useRoleDefault => 'Usar predefinição do meu papel';

  @override
  String get settingsSectionSpokenGuidance => 'Orientação por voz';

  @override
  String get speakTurnInstructions => 'Falar indicações de direção';

  @override
  String get settingsSectionHelmetHandlebar => 'Capacete e guiador';

  @override
  String get handlebarControllerLabel => 'Comando de guiador';

  @override
  String get duckBackgroundMusic => 'Baixar música durante os avisos';

  @override
  String get headsetWakeTone => 'Tom de ativação (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Usar áudio de chamada para avisos';

  @override
  String get testHelmetAudio => 'Testar áudio do capacete';

  @override
  String get playingHelmetAudioCheck => 'A reproduzir teste de áudio…';

  @override
  String get settingsSectionSafetyRecording =>
      'Segurança e gravação automática';

  @override
  String get crashDetectionTitle => 'Deteção de quedas';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Gravar automaticamente acima de $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mapas offline de viagem';

  @override
  String get regionalOfflinePacks => 'Pacotes regionais offline';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Escolha as regiões para o lançamento.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Aspeto';

  @override
  String get daytimeMapLabel => 'Mapa diurno';

  @override
  String get mapLayersTitle => 'Camadas do mapa';

  @override
  String get mapLayersSubtitle => 'Camadas opcionais visíveis no mapa';

  @override
  String get settingsSectionDistanceUnits => 'Unidades de distância';

  @override
  String get useAutomaticUnits => 'Usar unidades automáticas';

  @override
  String get settingsSectionHeatmap => 'Mapa de calor global';

  @override
  String get settingsSectionAbout => 'Sobre';

  @override
  String get privacyPolicyLabel => 'Política de privacidade';

  @override
  String get termsOfUseLabel => 'Termos de utilização';

  @override
  String get betaSupportLabel => 'Suporte da beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomia da mota';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomia habitual ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Aviso de reserva ($unit)';
  }

  @override
  String get clearTankRange => 'Limpar autonomia';

  @override
  String get roadQualityPreference => 'Preferência de estradas';

  @override
  String get stayOnMainUrbanRoads => 'Usar vias principais nas cidades';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Evitar vielas e atalhos residenciais estreitos';

  @override
  String roadRulesForCountry(String country) {
    return 'Regras de trânsito · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Fronteiras · $count países';
  }

  @override
  String get driveOnLeft => 'Condução à esquerda';

  @override
  String get driveOnRight => 'Condução à direita';

  @override
  String get camerasProhibited => 'Radares e alertas proibidos';

  @override
  String get fixedCamerasOnly => 'Apenas radares fixos';

  @override
  String get cameraAlertsAllowed => 'Alertas permitidos';

  @override
  String get noGeneralToll => 'Sem portagem geral';

  @override
  String get checkLocalTolls => 'Verificar portagens locais';

  @override
  String get checkLocalFuelGrade => 'Verificar combustível local';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Extras opcionais de planeamento. O passeio em grupo continua grátis.';

  @override
  String get tecProAlwaysFree =>
      'Sempre gratuito para todos os motociclistas e grupos. Entrar, alertas de segurança, marcação em cruzamentos, navegação solo e locais públicos nunca exigem Pro.';

  @override
  String get tecProOpenBeta =>
      'Todas as funcionalidades estão desbloqueadas na beta aberta. Os planos Pro chegam no lançamento público.';

  @override
  String get tecProFreeAndPro => 'Grátis e Pro';

  @override
  String get tecProPlans => 'Planos';

  @override
  String get tecProAvailableAtLaunch => 'Disponível no lançamento';

  @override
  String get tecProRestorePurchases => 'Restaurar compras';

  @override
  String get tecProRestoring => 'A restaurar…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continuar com $plan';
  }

  @override
  String get routeStyleDirect => 'Direta';

  @override
  String get routeStyleFlowing => 'Fluida';

  @override
  String get routeStyleTwisty => 'Curvas';

  @override
  String get routeStyleVeryTwisty => 'Muito sinuosa';

  @override
  String get navigateOrExportTitle => 'Navegar ou exportar';

  @override
  String get plannedFuelStopsTitle => 'Paragens de combustível';

  @override
  String get addFuelStopsToRoute => 'Adicionar abastecimentos à rota';

  @override
  String get contingencyBackupLabel => 'Paragem alternativa';

  @override
  String get saveOnFuelStrategy => 'Poupar combustível';

  @override
  String get balancedFuelStrategy => 'Equilibrada';

  @override
  String get minDetourStrategy => 'Desvio mínimo';

  @override
  String get navTurnLeft => 'Vire à esquerda';

  @override
  String get navTurnRight => 'Vire à direita';

  @override
  String get navSlightLeft => 'Mantenha-se ligeiramente à esquerda';

  @override
  String get navSlightRight => 'Mantenha-se ligeiramente à direita';

  @override
  String get navSharpLeft => 'Curva apertada à esquerda';

  @override
  String get navSharpRight => 'Curva apertada à direita';

  @override
  String get navMakeUTurn => 'Faça inversão de marcha';

  @override
  String get navContinueStraight => 'Siga em frente';

  @override
  String get navKeepLeft => 'Mantenha-se à esquerda';

  @override
  String get navKeepRight => 'Mantenha-se à direita';

  @override
  String get navArriveDestination => 'Chegou ao destino';

  @override
  String navRoundaboutExit(String exit) {
    return 'Na rotunda, saia na saída $exit';
  }
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get doneLabel => 'Concluído';

  @override
  String get cancelLabel => 'Cancelar';

  @override
  String get saveLabel => 'Salvar';

  @override
  String get backLabel => 'Voltar';

  @override
  String get openLabel => 'Abrir';

  @override
  String get loadLabel => 'Carregar';

  @override
  String get retryLabel => 'Tentar novamente';

  @override
  String get dismissLabel => 'Fechar';

  @override
  String get offLabel => 'Desativado';

  @override
  String get systemDefaultLabel => 'Idioma do sistema';

  @override
  String get groupLabel => 'Grupo';

  @override
  String get rideWithOthersLabel => 'Rodar em grupo';

  @override
  String get joinWithCodeLabel => 'Entrar com código';

  @override
  String get startGroupRideLabel => 'Iniciar rolê em grupo';

  @override
  String get joinRideLabel => 'Entrar no rolê';

  @override
  String get editRouteLabel => 'Editar rota';

  @override
  String get recordRouteLabel => 'Gravar rota';

  @override
  String get trySimulatedRideLabel => 'Testar rota simulada';

  @override
  String rejoinRideLabel(String code) {
    return 'Voltar para o grupo $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Carregar rota planejada';

  @override
  String get viewRideAndExportsLabel => 'Ver rota e exportar';

  @override
  String get shareRideDiagnosticsLabel => 'Compartilhar diagnóstico';

  @override
  String get retryRestoreLabel => 'Tentar restaurar novamente';

  @override
  String get keepCodeForNextTime => 'Manter este código para a próxima vez';

  @override
  String get forgetSavedCode => 'Esquecer código salvo';

  @override
  String get updateAppLabel => 'Atualizar Tail End Charlie';

  @override
  String get tryAgainLabel => 'Tentar novamente';

  @override
  String get scanInvitationTooltip => 'Escanear código de convite';

  @override
  String get pasteRideCodeTooltip => 'Colar código do grupo';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Alertar';

  @override
  String get tellGroupLabel => 'Ao grupo';

  @override
  String get leaveLabel => 'Sair';

  @override
  String get rainLockLabel => 'Trava chuva';

  @override
  String get followMeLabel => 'Centralizar';

  @override
  String get settingsSectionYou => 'Você';

  @override
  String get setUpRiderProfile => 'Configurar perfil do piloto';

  @override
  String get settingsSectionLanguage => 'Idioma';

  @override
  String get languagePickerTitle => 'Idioma do app';

  @override
  String get languageSearchHint => 'Buscar idiomas';

  @override
  String get languageSystemSubtitle => 'Segue o idioma do celular';

  @override
  String get settingsSectionRidingScreen => 'Tela de pilotagem';

  @override
  String get ridingDisplaySizeLabel => 'Tamanho em movimento';

  @override
  String get ridingDisplaySizeNote => 'Setas, direções e distâncias maiores.';

  @override
  String get showMappedSpeedLimit => 'Mostrar limite de velocidade';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limites do mapa em unidades locais. A sinalização da via sempre prevalece.';

  @override
  String get zoomMapWithSpeed => 'Ajustar zoom pela velocidade';

  @override
  String get showRouteTimeAndDistance => 'Mostrar tempo e distância';

  @override
  String get showGroupMiniMap => 'Mostrar minimapa do grupo';

  @override
  String get useRoleDefault => 'Usar padrão da minha função';

  @override
  String get settingsSectionSpokenGuidance => 'Orientação por voz';

  @override
  String get speakTurnInstructions => 'Falar instruções de curva';

  @override
  String get settingsSectionHelmetHandlebar => 'Capacete e guidão';

  @override
  String get handlebarControllerLabel => 'Controle de guidão';

  @override
  String get duckBackgroundMusic => 'Abaixar música durante avisos';

  @override
  String get headsetWakeTone => 'Tom de despertar (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Usar áudio de chamada nos avisos';

  @override
  String get testHelmetAudio => 'Testar áudio do capacete';

  @override
  String get playingHelmetAudioCheck => 'Reproduzindo teste de áudio…';

  @override
  String get settingsSectionSafetyRecording =>
      'Segurança e gravação automática';

  @override
  String get crashDetectionTitle => 'Detecção de queda';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Gravar automaticamente acima de $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mapas offline';

  @override
  String get regionalOfflinePacks => 'Pacotes regionais offline';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Escolha as regiões que deseja no lançamento.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Aparência';

  @override
  String get daytimeMapLabel => 'Mapa diurno';

  @override
  String get mapLayersTitle => 'Camadas do mapa';

  @override
  String get mapLayersSubtitle => 'Camadas opcionais exibidas no mapa';

  @override
  String get settingsSectionDistanceUnits => 'Unidades de distância';

  @override
  String get useAutomaticUnits => 'Usar unidades automáticas';

  @override
  String get settingsSectionHeatmap => 'Mapa de calor global';

  @override
  String get settingsSectionAbout => 'Sobre';

  @override
  String get privacyPolicyLabel => 'Política de privacidade';

  @override
  String get termsOfUseLabel => 'Termos de uso';

  @override
  String get betaSupportLabel => 'Suporte da beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomia da moto';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomia típica ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Aviso de reserva ($unit)';
  }

  @override
  String get clearTankRange => 'Limpar autonomia';

  @override
  String get roadQualityPreference => 'Tipo de estradas';

  @override
  String get stayOnMainUrbanRoads => 'Usar vias principais nas cidades';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Evitar becos e atalhos residenciais estreitos';

  @override
  String roadRulesForCountry(String country) {
    return 'Regras de trânsito · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Fronteiras · $count países';
  }

  @override
  String get driveOnLeft => 'Mão inglesa (esquerda)';

  @override
  String get driveOnRight => 'Mão direita';

  @override
  String get camerasProhibited => 'Radares e alertas proibidos';

  @override
  String get fixedCamerasOnly => 'Somente radares fixos';

  @override
  String get cameraAlertsAllowed => 'Alertas permitidos';

  @override
  String get noGeneralToll => 'Sem pedágio geral';

  @override
  String get checkLocalTolls => 'Conferir pedágios locais';

  @override
  String get checkLocalFuelGrade => 'Conferir combustível local';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Recursos extras de planejamento. Rodar em grupo continua grátis.';

  @override
  String get tecProAlwaysFree =>
      'Sempre grátis para cada piloto e grupo. Entrar, alertas de segurança, marcação em cruzamentos, navegação solo e locais públicos nunca exigem Pro.';

  @override
  String get tecProOpenBeta =>
      'Todos os recursos estão liberados no beta aberto. Os planos Pro serão ativados no lançamento público.';

  @override
  String get tecProFreeAndPro => 'Grátis e Pro';

  @override
  String get tecProPlans => 'Planos';

  @override
  String get tecProAvailableAtLaunch => 'Disponível no lançamento';

  @override
  String get tecProRestorePurchases => 'Restaurar compras';

  @override
  String get tecProRestoring => 'Restaurando…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continuar com $plan';
  }

  @override
  String get routeStyleDirect => 'Direta';

  @override
  String get routeStyleFlowing => 'Fluida';

  @override
  String get routeStyleTwisty => 'Curvas';

  @override
  String get routeStyleVeryTwisty => 'Muito sinuosa';

  @override
  String get navigateOrExportTitle => 'Navegar ou exportar';

  @override
  String get plannedFuelStopsTitle => 'Paradas de abastecimento';

  @override
  String get addFuelStopsToRoute => 'Adicionar postos à rota';

  @override
  String get contingencyBackupLabel => 'Posto reserva';

  @override
  String get saveOnFuelStrategy => 'Economizar combustível';

  @override
  String get balancedFuelStrategy => 'Equilibrada';

  @override
  String get minDetourStrategy => 'Menor desvio';

  @override
  String get navTurnLeft => 'Vire à esquerda';

  @override
  String get navTurnRight => 'Vire à direita';

  @override
  String get navSlightLeft => 'Pegue leve à esquerda';

  @override
  String get navSlightRight => 'Pegue leve à direita';

  @override
  String get navSharpLeft => 'Curva fechada à esquerda';

  @override
  String get navSharpRight => 'Curva fechada à direita';

  @override
  String get navMakeUTurn => 'Faça o retorno';

  @override
  String get navContinueStraight => 'Siga em frente';

  @override
  String get navKeepLeft => 'Mantenha-se à esquerda';

  @override
  String get navKeepRight => 'Mantenha-se à direita';

  @override
  String get navArriveDestination => 'Você chegou ao destino';

  @override
  String navRoundaboutExit(String exit) {
    return 'Na rotatória, pegue a saída $exit';
  }
}
