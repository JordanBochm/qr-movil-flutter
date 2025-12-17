/*
 * ============================================================================
 * Project:        Order QR Mobile - Focus
 * File:           app_icons.dart
 * Author:         CETAM Development Team
 * Creation Date:  2025-11-27
 * Version:        5.0.0
 * Description:    Catálogo centralizado de íconos según estándares CETAM v4.0
 * Dependencies:   font_awesome_flutter
 * Notes:          Font Awesome Solid ÚNICAMENTE - NO usar Material Icons
 * Changelog:      v5.0.0 - Migración completa a Font Awesome Solid
 *                 v5.1.0 - Converted to enum with map for type safety
 * ============================================================================
 */

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Catálogo de nombres de íconos estandarizados CETAM v4.0
///
/// Uso: `AppIcon(name: AppIconName.user)`
///
/// Ventajas:
/// - Consistencia visual en toda la aplicación
/// - Fácil reemplazo si cambiamos de biblioteca de íconos
/// - Autocomplete en el IDE
/// - Nombres semánticos en lugar de técnicos
/// - Type safety con enum
enum AppIconName {
  // 👤 USUARIOS Y PERFILES
  user,
  userCircle,
  userAdd,
  userRemove,
  userGroup,
  userTie,

  // ✏️ ACCIONES CRUD
  add,
  create,
  edit,
  delete,
  view,
  save,
  cancel,
  send,
  download,
  upload,
  search,
  searchOff,
  refresh,

  // 🔔 ESTADOS Y NOTIFICACIONES
  success,
  checkCircleOutline,
  error,
  errorOutline,
  warning,
  info,
  infoOutline,
  pending,
  check,
  checkDouble,
  notification,
  notificationOff,

  // 📁 ARCHIVOS Y DOCUMENTOS
  file,
  filePdf,
  fileWord,
  fileExcel,
  fileImage,
  folder,
  folderOpen,
  attachment,

  // 🏠 NAVEGACIÓN
  home,
  dashboard,
  menu,
  back,
  forward,
  up,
  down,
  arrowForwardIos,
  close,
  externalLink,

  // ⚙️ CONFIGURACIÓN Y PROCESOS
  settings,
  loading,
  process,
  sync,

  // 💰 FINANZAS
  money,
  coins,
  card,
  invoice,
  chartUp,
  chartDown,

  // 📧 COMUNICACIÓN
  email,
  phone,
  chat,
  support,
  help,

  // 📋 LISTAS Y FILTROS
  list,
  listOrdered,
  filter,
  filterAlt,
  filterAltOutlined,
  sort,
  sortUp,
  sortDown,
  checkList,

  // 🔐 SEGURIDAD
  login,
  logout,
  lock,
  lockOutline,
  unlock,
  phoneLinkLock,
  key,
  shield,
  fingerprint,
  faceId,
  security,

  // 📊 REPORTES
  report,
  reportBar,
  reportPie,
  print,
  downloadReport,

  // 🛒 ORDEN QR ESPECÍFICOS
  qrCode,
  qrScan,
  order,
  orderActive,
  orderReady,
  orderDelivered,
  orderCancelled,
  business,
  businessOutlined,
  store,
  directions,
  localShipping,
  map,
  location,
  gpsFixed,
  premium,
  workspacePremium,
}

/// Mapa que relaciona cada enum con su IconData de Font Awesome
const Map<AppIconName, IconData> kAppIconMap = {
  // 👤 USUARIOS Y PERFILES
  AppIconName.user: FontAwesomeIcons.user,
  AppIconName.userCircle: FontAwesomeIcons.circleUser,
  AppIconName.userAdd: FontAwesomeIcons.userPlus,
  AppIconName.userRemove: FontAwesomeIcons.userMinus,
  AppIconName.userGroup: FontAwesomeIcons.userGroup,
  AppIconName.userTie: FontAwesomeIcons.userTie,

  // ✏️ ACCIONES CRUD
  AppIconName.add: FontAwesomeIcons.plus,
  AppIconName.create: FontAwesomeIcons.plus,
  AppIconName.edit: FontAwesomeIcons.penToSquare,
  AppIconName.delete: FontAwesomeIcons.trash,
  AppIconName.view: FontAwesomeIcons.eye,
  AppIconName.save: FontAwesomeIcons.floppyDisk,
  AppIconName.cancel: FontAwesomeIcons.xmark,
  AppIconName.send: FontAwesomeIcons.paperPlane,
  AppIconName.download: FontAwesomeIcons.download,
  AppIconName.upload: FontAwesomeIcons.upload,
  AppIconName.search: FontAwesomeIcons.magnifyingGlass,
  AppIconName.searchOff: FontAwesomeIcons.magnifyingGlass,
  AppIconName.refresh: FontAwesomeIcons.arrowsRotate,

  // 🔔 ESTADOS Y NOTIFICACIONES
  AppIconName.success: FontAwesomeIcons.circleCheck,
  AppIconName.checkCircleOutline: FontAwesomeIcons.circleCheck,
  AppIconName.error: FontAwesomeIcons.circleXmark,
  AppIconName.errorOutline: FontAwesomeIcons.circleExclamation,
  AppIconName.warning: FontAwesomeIcons.triangleExclamation,
  AppIconName.info: FontAwesomeIcons.circleInfo,
  AppIconName.infoOutline: FontAwesomeIcons.circleInfo,
  AppIconName.pending: FontAwesomeIcons.clock,
  AppIconName.check: FontAwesomeIcons.check,
  AppIconName.checkDouble: FontAwesomeIcons.checkDouble,
  AppIconName.notification: FontAwesomeIcons.bell,
  AppIconName.notificationOff: FontAwesomeIcons.bellSlash,

  // 📁 ARCHIVOS Y DOCUMENTOS
  AppIconName.file: FontAwesomeIcons.file,
  AppIconName.filePdf: FontAwesomeIcons.filePdf,
  AppIconName.fileWord: FontAwesomeIcons.fileWord,
  AppIconName.fileExcel: FontAwesomeIcons.fileExcel,
  AppIconName.fileImage: FontAwesomeIcons.fileImage,
  AppIconName.folder: FontAwesomeIcons.folder,
  AppIconName.folderOpen: FontAwesomeIcons.folderOpen,
  AppIconName.attachment: FontAwesomeIcons.paperclip,

  // 🏠 NAVEGACIÓN
  AppIconName.home: FontAwesomeIcons.house,
  AppIconName.dashboard: FontAwesomeIcons.tableCellsLarge,
  AppIconName.menu: FontAwesomeIcons.bars,
  AppIconName.back: FontAwesomeIcons.arrowLeft,
  AppIconName.forward: FontAwesomeIcons.arrowRight,
  AppIconName.up: FontAwesomeIcons.arrowUp,
  AppIconName.down: FontAwesomeIcons.arrowDown,
  AppIconName.arrowForwardIos: FontAwesomeIcons.chevronRight,
  AppIconName.close: FontAwesomeIcons.xmark,
  AppIconName.externalLink: FontAwesomeIcons.arrowUpRightFromSquare,

  // ⚙️ CONFIGURACIÓN Y PROCESOS
  AppIconName.settings: FontAwesomeIcons.gear,
  AppIconName.loading: FontAwesomeIcons.hourglassHalf,
  AppIconName.process: FontAwesomeIcons.arrowsRotate,
  AppIconName.sync: FontAwesomeIcons.arrowsRotate,

  // 💰 FINANZAS
  AppIconName.money: FontAwesomeIcons.dollarSign,
  AppIconName.coins: FontAwesomeIcons.coins,
  AppIconName.card: FontAwesomeIcons.creditCard,
  AppIconName.invoice: FontAwesomeIcons.fileInvoiceDollar,
  AppIconName.chartUp: FontAwesomeIcons.chartLine,
  AppIconName.chartDown: FontAwesomeIcons.chartColumn,

  // 📧 COMUNICACIÓN
  AppIconName.email: FontAwesomeIcons.envelope,
  AppIconName.phone: FontAwesomeIcons.phone,
  AppIconName.chat: FontAwesomeIcons.comment,
  AppIconName.support: FontAwesomeIcons.headset,
  AppIconName.help: FontAwesomeIcons.circleQuestion,

  // 📋 LISTAS Y FILTROS
  AppIconName.list: FontAwesomeIcons.list,
  AppIconName.listOrdered: FontAwesomeIcons.listOl,
  AppIconName.filter: FontAwesomeIcons.filter,
  AppIconName.filterAlt: FontAwesomeIcons.filter,
  AppIconName.filterAltOutlined: FontAwesomeIcons.filter,
  AppIconName.sort: FontAwesomeIcons.arrowDownWideShort,
  AppIconName.sortUp: FontAwesomeIcons.arrowUp,
  AppIconName.sortDown: FontAwesomeIcons.arrowDown,
  AppIconName.checkList: FontAwesomeIcons.listCheck,

  // 🔐 SEGURIDAD
  AppIconName.login: FontAwesomeIcons.arrowRightToBracket,
  AppIconName.logout: FontAwesomeIcons.arrowRightFromBracket,
  AppIconName.lock: FontAwesomeIcons.lock,
  AppIconName.lockOutline: FontAwesomeIcons.lock,
  AppIconName.unlock: FontAwesomeIcons.lockOpen,
  AppIconName.phoneLinkLock: FontAwesomeIcons.mobileScreenButton,
  AppIconName.key: FontAwesomeIcons.key,
  AppIconName.shield: FontAwesomeIcons.shield,
  AppIconName.fingerprint: FontAwesomeIcons.fingerprint,
  AppIconName.faceId: FontAwesomeIcons.faceSmile,
  AppIconName.security: FontAwesomeIcons.shieldHalved,

  // 📊 REPORTES
  AppIconName.report: FontAwesomeIcons.chartSimple,
  AppIconName.reportBar: FontAwesomeIcons.chartColumn,
  AppIconName.reportPie: FontAwesomeIcons.chartPie,
  AppIconName.print: FontAwesomeIcons.print,
  AppIconName.downloadReport: FontAwesomeIcons.fileArrowDown,

  // 🛒 ORDEN QR ESPECÍFICOS
  AppIconName.qrCode: FontAwesomeIcons.qrcode,
  AppIconName.qrScan: FontAwesomeIcons.qrcode,
  AppIconName.order: FontAwesomeIcons.receipt,
  AppIconName.orderActive: FontAwesomeIcons.clockRotateLeft,
  AppIconName.orderReady: FontAwesomeIcons.circleCheck,
  AppIconName.orderDelivered: FontAwesomeIcons.circleCheck,
  AppIconName.orderCancelled: FontAwesomeIcons.circleXmark,
  AppIconName.business: FontAwesomeIcons.building,
  AppIconName.businessOutlined: FontAwesomeIcons.building,
  AppIconName.store: FontAwesomeIcons.store,
  AppIconName.directions: FontAwesomeIcons.locationArrow,
  AppIconName.localShipping: FontAwesomeIcons.truck,
  AppIconName.map: FontAwesomeIcons.map,
  AppIconName.location: FontAwesomeIcons.locationDot,
  AppIconName.gpsFixed: FontAwesomeIcons.locationCrosshairs,
  AppIconName.premium: FontAwesomeIcons.crown,
  AppIconName.workspacePremium: FontAwesomeIcons.crown,
};
