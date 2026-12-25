// Контурные значки «Стекла»: контуры из макета (zakazet-design-glass/src/kit.py)
// + дополнения. Дополнения — значки, которых в макете нет, а на кассе они
// нужны (глаз пароля, камера, ручка порядка, стрелка вправо); нарисованы в
// том же стиле: рамка 24, линия 2, скруглённые концы, без заливки.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Имена контурных значков макета «Стекло» (рамка 24, линия 2, скруглённые концы).
enum GlassIcons {
  chevL,
  chevR,
  chevD,
  chevU,
  back,
  plus,
  minus,
  x,
  check,
  search,
  print,
  trash,
  percent,
  clock,
  users,
  user,
  tables,
  receipt,
  chart,
  box,
  book,
  sliders,
  bag,
  truck,
  calendar,
  bell,
  wifi,
  lock,
  split,
  move,
  comment,
  cash,
  card,
  phone,
  file,
  folder,
  more,
  send,
  play,
  stop,
  bksp,
  alert,
  edit,
  ban,
  kbd,
  wallet,
  logout,
  ball,
  pin,
  star,
  list,
  down,
  up,
  swap,
  tag,
  home,

  // Дополнения — в макете их нет.
  eye,
  eyeOff,
  camera,
  grip,
  forward,
}

const Map<GlassIcons, String> _paths = <GlassIcons, String>{
  GlassIcons.chevL: '<path d="M15 18l-6-6 6-6"/>',
  GlassIcons.chevR: '<path d="M9 18l6-6-6-6"/>',
  GlassIcons.chevD: '<path d="M6 9l6 6 6-6"/>',
  GlassIcons.chevU: '<path d="M18 15l-6-6-6 6"/>',
  GlassIcons.back: '<path d="M19 12H5M12 19l-7-7 7-7"/>',
  GlassIcons.plus: '<path d="M12 5v14M5 12h14"/>',
  GlassIcons.minus: '<path d="M5 12h14"/>',
  GlassIcons.x: '<path d="M18 6L6 18M6 6l12 12"/>',
  GlassIcons.check: '<path d="M20 6L9 17l-5-5"/>',
  GlassIcons.search:
      '<circle cx="11" cy="11" r="7"/><path d="M21 21l-4.3-4.3"/>',
  GlassIcons.print:
      '<path d="M6 9V3h12v6"/><path d="M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2"/><rect x="6" y="14" width="12" height="7"/>',
  GlassIcons.trash:
      '<path d="M3 6h18M8 6V4h8v2M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6M10 11v6M14 11v6"/>',
  GlassIcons.percent:
      '<path d="M19 5L5 19"/><circle cx="6.5" cy="6.5" r="2.5"/><circle cx="17.5" cy="17.5" r="2.5"/>',
  GlassIcons.clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  GlassIcons.users:
      '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/>',
  GlassIcons.user:
      '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  GlassIcons.tables:
      '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/>',
  GlassIcons.receipt:
      '<path d="M5 3v18l2.3-1.4L9.7 21l2.3-1.4 2.3 1.4 2.4-1.4L19 21V3H5Z"/><path d="M9 8h6M9 12h6M9 16h3"/>',
  GlassIcons.chart:
      '<path d="M3 3v18h18"/><path d="M8 17v-5M13 17V8M18 17v-9"/>',
  GlassIcons.box:
      '<path d="M21 8l-9-5-9 5v8l9 5 9-5V8Z"/><path d="M3 8l9 5 9-5M12 13v8"/>',
  GlassIcons.book:
      '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5v14Z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
  GlassIcons.sliders:
      '<path d="M4 6h8M16 6h4M4 12h2M10 12h10M4 18h10M18 18h2"/><circle cx="14" cy="6" r="2"/><circle cx="8" cy="12" r="2"/><circle cx="16" cy="18" r="2"/>',
  GlassIcons.bag:
      '<path d="M6 7h12l1 14H5L6 7Z"/><path d="M9 7V5a3 3 0 0 1 6 0v2"/>',
  GlassIcons.truck:
      '<path d="M1 6h13v10H1z"/><path d="M14 9h4l4 4v3h-8V9Z"/><circle cx="6" cy="18" r="2"/><circle cx="18" cy="18" r="2"/>',
  GlassIcons.calendar:
      '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',
  GlassIcons.bell:
      '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 8 3 9H3c0-1 3-2 3-9Z"/><path d="M10 21a2 2 0 0 0 4 0"/>',
  GlassIcons.wifi:
      '<path d="M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a14 14 0 0 1 20 0M12 20h.01"/>',
  GlassIcons.lock:
      '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
  GlassIcons.split:
      '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M12 4v16"/>',
  GlassIcons.move: '<path d="M8 3L4 7l4 4M4 7h16M16 21l4-4-4-4M20 17H4"/>',
  GlassIcons.comment:
      '<path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v10Z"/>',
  GlassIcons.cash:
      '<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="3"/><path d="M6 12h.01M18 12h.01"/>',
  GlassIcons.card:
      '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/>',
  GlassIcons.phone:
      '<rect x="7" y="2" width="10" height="20" rx="2"/><path d="M11 18h2"/>',
  GlassIcons.file:
      '<path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9l-6-6Z"/><path d="M14 3v6h6M8 13h8M8 17h5"/>',
  GlassIcons.folder:
      '<path d="M3 6a2 2 0 0 1 2-2h4l2 3h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6Z"/>',
  GlassIcons.more:
      '<circle cx="5" cy="12" r="1.4"/><circle cx="12" cy="12" r="1.4"/><circle cx="19" cy="12" r="1.4"/>',
  GlassIcons.send: '<path d="M22 2L11 13M22 2l-7 20-4-9-9-4 20-7Z"/>',
  GlassIcons.play: '<path d="M7 4l13 8-13 8V4Z"/>',
  GlassIcons.stop: '<rect x="5" y="5" width="14" height="14" rx="2"/>',
  GlassIcons.bksp:
      '<path d="M21 5H9l-7 7 7 7h12a1 1 0 0 0 1-1V6a1 1 0 0 0-1-1Z"/><path d="M17 9l-5 5M12 9l5 5"/>',
  GlassIcons.alert:
      '<path d="M12 3l10 18H2L12 3Z"/><path d="M12 10v5M12 18h.01"/>',
  GlassIcons.edit: '<path d="M4 20h4L20 8l-4-4L4 16v4Z"/>',
  GlassIcons.ban:
      '<circle cx="12" cy="12" r="9"/><path d="M5.6 5.6l12.8 12.8"/>',
  GlassIcons.kbd:
      '<rect x="2" y="6" width="20" height="12" rx="2"/><path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10"/>',
  GlassIcons.wallet:
      '<path d="M3 7a2 2 0 0 1 2-2h13v4"/><path d="M3 7v10a2 2 0 0 0 2 2h15V9H5a2 2 0 0 1-2-2Z"/><path d="M16 14h.01"/>',
  GlassIcons.logout:
      '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/>',
  GlassIcons.ball:
      '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="10" r="3"/>',
  GlassIcons.pin:
      '<path d="M12 22s7-6.2 7-12a7 7 0 0 0-14 0c0 5.8 7 12 7 12Z"/><circle cx="12" cy="10" r="2.5"/>',
  GlassIcons.star:
      '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.500l6.1-.9L12 3Z"/>',
  GlassIcons.list:
      '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
  GlassIcons.down: '<path d="M12 5v14M5 12l7 7 7-7"/>',
  GlassIcons.up: '<path d="M12 19V5M5 12l7-7 7 7"/>',
  GlassIcons.swap: '<path d="M7 4v16M3 8l4-4 4 4M17 20V4M13 16l4 4 4-4"/>',
  GlassIcons.tag: '<path d="M3 12V4h8l10 10-8 8L3 12Z"/><path d="M7.5 8h.01"/>',
  GlassIcons.home:
      '<path d="M3 11l9-8 9 8v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1v-9Z"/>',
  GlassIcons.eye:
      '<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8Z"/><circle cx="12" cy="12" r="3"/>',
  GlassIcons.eyeOff:
      '<path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19M14.12 14.12a3 3 0 1 1-4.24-4.24"/><path d="M2 2l20 20"/>',
  GlassIcons.camera:
      '<path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h3.5l2-3h5l2 3H20a2 2 0 0 1 2 2v11Z"/><circle cx="12" cy="13" r="4"/>',
  GlassIcons.grip:
      '<circle cx="9" cy="5" r="1.4"/><circle cx="9" cy="12" r="1.4"/><circle cx="9" cy="19" r="1.4"/><circle cx="15" cy="5" r="1.4"/><circle cx="15" cy="12" r="1.4"/><circle cx="15" cy="19" r="1.4"/>',
  GlassIcons.forward: '<path d="M5 12h14M12 5l7 7-7 7"/>',
};

/// Какой значок макета заменяет значок Material. Чего здесь нет — рисуется
/// прежним значком Material.
final Map<IconData, GlassIcons> _fromMaterial = <IconData, GlassIcons>{
  Icons.chevron_left: GlassIcons.chevL,
  Icons.keyboard_arrow_left: GlassIcons.chevL,
  Icons.arrow_back_ios: GlassIcons.chevL,
  Icons.arrow_back_ios_new: GlassIcons.chevL,
  Icons.navigate_before: GlassIcons.chevL,
  Icons.chevron_right: GlassIcons.chevR,
  Icons.keyboard_arrow_right: GlassIcons.chevR,
  Icons.arrow_forward_ios: GlassIcons.chevR,
  Icons.navigate_next: GlassIcons.chevR,
  Icons.expand_more: GlassIcons.chevD,
  Icons.keyboard_arrow_down: GlassIcons.chevD,
  Icons.arrow_drop_down: GlassIcons.chevD,
  Icons.expand_less: GlassIcons.chevU,
  Icons.keyboard_arrow_up: GlassIcons.chevU,
  Icons.arrow_drop_up: GlassIcons.chevU,
  Icons.arrow_back: GlassIcons.back,
  Icons.add: GlassIcons.plus,
  Icons.remove: GlassIcons.minus,
  Icons.close: GlassIcons.x,
  Icons.clear: GlassIcons.x,
  Icons.check: GlassIcons.check,
  Icons.done: GlassIcons.check,
  Icons.search: GlassIcons.search,
  Icons.print: GlassIcons.print,
  Icons.print_outlined: GlassIcons.print,
  Icons.local_printshop: GlassIcons.print,
  Icons.local_printshop_outlined: GlassIcons.print,
  Icons.delete: GlassIcons.trash,
  Icons.delete_outline: GlassIcons.trash,
  Icons.delete_outlined: GlassIcons.trash,
  Icons.delete_forever: GlassIcons.trash,
  Icons.delete_forever_outlined: GlassIcons.trash,
  Icons.delete_sweep: GlassIcons.trash,
  Icons.delete_sweep_outlined: GlassIcons.trash,
  Icons.percent: GlassIcons.percent,
  Icons.discount: GlassIcons.percent,
  Icons.discount_outlined: GlassIcons.percent,
  Icons.access_time: GlassIcons.clock,
  Icons.schedule: GlassIcons.clock,
  Icons.access_time_outlined: GlassIcons.clock,
  Icons.schedule_outlined: GlassIcons.clock,
  Icons.timer: GlassIcons.clock,
  Icons.timer_outlined: GlassIcons.clock,
  Icons.history: GlassIcons.clock,
  Icons.hourglass_empty: GlassIcons.clock,
  Icons.hourglass_bottom: GlassIcons.clock,
  Icons.people: GlassIcons.users,
  Icons.people_outline: GlassIcons.users,
  Icons.people_outlined: GlassIcons.users,
  Icons.group: GlassIcons.users,
  Icons.group_outlined: GlassIcons.users,
  Icons.groups: GlassIcons.users,
  Icons.groups_outlined: GlassIcons.users,
  Icons.groups_2_outlined: GlassIcons.users,
  Icons.person: GlassIcons.user,
  Icons.person_outline: GlassIcons.user,
  Icons.person_outlined: GlassIcons.user,
  Icons.account_circle: GlassIcons.user,
  Icons.account_circle_outlined: GlassIcons.user,
  Icons.grid_view: GlassIcons.tables,
  Icons.grid_view_outlined: GlassIcons.tables,
  Icons.table_restaurant: GlassIcons.tables,
  Icons.table_restaurant_outlined: GlassIcons.tables,
  Icons.table_bar: GlassIcons.tables,
  Icons.table_bar_outlined: GlassIcons.tables,
  Icons.dashboard: GlassIcons.tables,
  Icons.dashboard_outlined: GlassIcons.tables,
  Icons.apps: GlassIcons.tables,
  Icons.receipt_long: GlassIcons.receipt,
  Icons.receipt_long_outlined: GlassIcons.receipt,
  Icons.receipt: GlassIcons.receipt,
  Icons.receipt_outlined: GlassIcons.receipt,
  Icons.bar_chart: GlassIcons.chart,
  Icons.bar_chart_outlined: GlassIcons.chart,
  Icons.insights: GlassIcons.chart,
  Icons.insights_outlined: GlassIcons.chart,
  Icons.analytics: GlassIcons.chart,
  Icons.analytics_outlined: GlassIcons.chart,
  Icons.leaderboard: GlassIcons.chart,
  Icons.leaderboard_outlined: GlassIcons.chart,
  Icons.inventory_2: GlassIcons.box,
  Icons.inventory_2_outlined: GlassIcons.box,
  Icons.inventory: GlassIcons.box,
  Icons.inventory_outlined: GlassIcons.box,
  Icons.menu_book: GlassIcons.book,
  Icons.menu_book_outlined: GlassIcons.book,
  Icons.restaurant_menu: GlassIcons.book,
  Icons.restaurant: GlassIcons.book,
  Icons.restaurant_outlined: GlassIcons.book,
  Icons.book: GlassIcons.book,
  Icons.book_outlined: GlassIcons.book,
  Icons.tune: GlassIcons.sliders,
  Icons.tune_outlined: GlassIcons.sliders,
  Icons.settings: GlassIcons.sliders,
  Icons.settings_outlined: GlassIcons.sliders,
  Icons.shopping_bag: GlassIcons.bag,
  Icons.shopping_bag_outlined: GlassIcons.bag,
  Icons.takeout_dining: GlassIcons.bag,
  Icons.takeout_dining_outlined: GlassIcons.bag,
  Icons.local_mall: GlassIcons.bag,
  Icons.local_mall_outlined: GlassIcons.bag,
  Icons.local_shipping: GlassIcons.truck,
  Icons.local_shipping_outlined: GlassIcons.truck,
  Icons.delivery_dining: GlassIcons.truck,
  Icons.delivery_dining_outlined: GlassIcons.truck,
  Icons.calendar_today: GlassIcons.calendar,
  Icons.calendar_today_outlined: GlassIcons.calendar,
  Icons.event: GlassIcons.calendar,
  Icons.event_outlined: GlassIcons.calendar,
  Icons.calendar_month: GlassIcons.calendar,
  Icons.calendar_month_outlined: GlassIcons.calendar,
  Icons.date_range: GlassIcons.calendar,
  Icons.date_range_outlined: GlassIcons.calendar,
  Icons.event_available: GlassIcons.calendar,
  Icons.event_available_outlined: GlassIcons.calendar,
  Icons.notifications: GlassIcons.bell,
  Icons.notifications_outlined: GlassIcons.bell,
  Icons.notifications_none: GlassIcons.bell,
  Icons.notifications_active: GlassIcons.bell,
  Icons.notifications_active_outlined: GlassIcons.bell,
  Icons.wifi: GlassIcons.wifi,
  Icons.sync: GlassIcons.wifi,
  Icons.cloud_sync: GlassIcons.wifi,
  Icons.cloud_sync_outlined: GlassIcons.wifi,
  Icons.lock: GlassIcons.lock,
  Icons.lock_outline: GlassIcons.lock,
  Icons.lock_outlined: GlassIcons.lock,
  Icons.call_split: GlassIcons.split,
  Icons.vertical_split: GlassIcons.split,
  Icons.vertical_split_outlined: GlassIcons.split,
  Icons.swap_horiz: GlassIcons.move,
  Icons.sync_alt: GlassIcons.move,
  Icons.compare_arrows: GlassIcons.move,
  Icons.comment: GlassIcons.comment,
  Icons.comment_outlined: GlassIcons.comment,
  Icons.chat_bubble_outline: GlassIcons.comment,
  Icons.chat_bubble_outline_outlined: GlassIcons.comment,
  Icons.sticky_note_2_outlined: GlassIcons.comment,
  Icons.note_alt_outlined: GlassIcons.comment,
  Icons.notes: GlassIcons.comment,
  Icons.payments: GlassIcons.cash,
  Icons.payments_outlined: GlassIcons.cash,
  Icons.money: GlassIcons.cash,
  Icons.attach_money: GlassIcons.cash,
  Icons.local_atm: GlassIcons.cash,
  Icons.local_atm_outlined: GlassIcons.cash,
  Icons.point_of_sale: GlassIcons.cash,
  Icons.point_of_sale_outlined: GlassIcons.cash,
  Icons.credit_card: GlassIcons.card,
  Icons.credit_card_outlined: GlassIcons.card,
  Icons.payment: GlassIcons.card,
  Icons.payment_outlined: GlassIcons.card,
  Icons.phone: GlassIcons.phone,
  Icons.phone_outlined: GlassIcons.phone,
  Icons.call: GlassIcons.phone,
  Icons.call_outlined: GlassIcons.phone,
  Icons.phone_android: GlassIcons.phone,
  Icons.phone_android_outlined: GlassIcons.phone,
  Icons.smartphone: GlassIcons.phone,
  Icons.description: GlassIcons.file,
  Icons.description_outlined: GlassIcons.file,
  Icons.article: GlassIcons.file,
  Icons.article_outlined: GlassIcons.file,
  Icons.insert_drive_file_outlined: GlassIcons.file,
  Icons.assignment_outlined: GlassIcons.file,
  Icons.assignment_ind_outlined: GlassIcons.file,
  Icons.folder: GlassIcons.folder,
  Icons.folder_outlined: GlassIcons.folder,
  Icons.folder_open: GlassIcons.folder,
  Icons.folder_open_outlined: GlassIcons.folder,
  Icons.create_new_folder: GlassIcons.folder,
  Icons.create_new_folder_outlined: GlassIcons.folder,
  Icons.category: GlassIcons.folder,
  Icons.category_outlined: GlassIcons.folder,
  Icons.more_horiz: GlassIcons.more,
  Icons.more_vert: GlassIcons.more,
  Icons.send: GlassIcons.send,
  Icons.send_outlined: GlassIcons.send,
  Icons.play_arrow: GlassIcons.play,
  Icons.play_arrow_outlined: GlassIcons.play,
  Icons.play_circle_outline: GlassIcons.play,
  Icons.stop: GlassIcons.stop,
  Icons.stop_outlined: GlassIcons.stop,
  Icons.stop_circle_outlined: GlassIcons.stop,
  Icons.backspace: GlassIcons.bksp,
  Icons.backspace_outlined: GlassIcons.bksp,
  Icons.warning: GlassIcons.alert,
  Icons.warning_amber: GlassIcons.alert,
  Icons.warning_amber_outlined: GlassIcons.alert,
  Icons.warning_outlined: GlassIcons.alert,
  Icons.error_outline: GlassIcons.alert,
  Icons.report_problem_outlined: GlassIcons.alert,
  Icons.edit: GlassIcons.edit,
  Icons.edit_outlined: GlassIcons.edit,
  Icons.mode_edit: GlassIcons.edit,
  Icons.mode_edit_outlined: GlassIcons.edit,
  Icons.create: GlassIcons.edit,
  Icons.create_outlined: GlassIcons.edit,
  Icons.drive_file_rename_outline: GlassIcons.edit,
  Icons.storefront_outlined: GlassIcons.edit,
  Icons.block: GlassIcons.ban,
  Icons.block_outlined: GlassIcons.ban,
  Icons.do_not_disturb: GlassIcons.ban,
  Icons.do_not_disturb_alt: GlassIcons.ban,
  Icons.cancel_outlined: GlassIcons.ban,
  Icons.not_interested: GlassIcons.ban,
  Icons.keyboard: GlassIcons.kbd,
  Icons.keyboard_outlined: GlassIcons.kbd,
  Icons.keyboard_alt_outlined: GlassIcons.kbd,
  Icons.account_balance_wallet: GlassIcons.wallet,
  Icons.account_balance_wallet_outlined: GlassIcons.wallet,
  Icons.wallet: GlassIcons.wallet,
  Icons.wallet_outlined: GlassIcons.wallet,
  Icons.logout: GlassIcons.logout,
  Icons.logout_outlined: GlassIcons.logout,
  Icons.exit_to_app: GlassIcons.logout,
  Icons.sports_bar: GlassIcons.ball,
  Icons.sports_esports: GlassIcons.ball,
  Icons.sports_esports_outlined: GlassIcons.ball,
  Icons.sports_baseball_outlined: GlassIcons.ball,
  Icons.location_on: GlassIcons.pin,
  Icons.location_on_outlined: GlassIcons.pin,
  Icons.place: GlassIcons.pin,
  Icons.place_outlined: GlassIcons.pin,
  Icons.pin_drop_outlined: GlassIcons.pin,
  Icons.room: GlassIcons.pin,
  Icons.star: GlassIcons.star,
  Icons.star_border: GlassIcons.star,
  Icons.star_outline: GlassIcons.star,
  Icons.star_outlined: GlassIcons.star,
  Icons.list: GlassIcons.list,
  Icons.format_list_bulleted: GlassIcons.list,
  Icons.list_alt: GlassIcons.list,
  Icons.list_alt_outlined: GlassIcons.list,
  Icons.sort: GlassIcons.list,
  Icons.view_list: GlassIcons.list,
  Icons.view_list_outlined: GlassIcons.list,
  Icons.arrow_downward: GlassIcons.down,
  Icons.south: GlassIcons.down,
  Icons.download: GlassIcons.down,
  Icons.download_outlined: GlassIcons.down,
  Icons.file_download_outlined: GlassIcons.down,
  Icons.arrow_upward: GlassIcons.up,
  Icons.north: GlassIcons.up,
  Icons.upload: GlassIcons.up,
  Icons.upload_outlined: GlassIcons.up,
  Icons.swap_vert: GlassIcons.swap,
  Icons.import_export: GlassIcons.swap,
  Icons.refresh: GlassIcons.swap,
  Icons.autorenew: GlassIcons.swap,
  Icons.sell: GlassIcons.tag,
  Icons.sell_outlined: GlassIcons.tag,
  Icons.local_offer: GlassIcons.tag,
  Icons.local_offer_outlined: GlassIcons.tag,
  Icons.label: GlassIcons.tag,
  Icons.label_outlined: GlassIcons.tag,
  Icons.home: GlassIcons.home,
  Icons.home_outlined: GlassIcons.home,
  Icons.visibility: GlassIcons.eye,
  Icons.visibility_outlined: GlassIcons.eye,
  Icons.remove_red_eye: GlassIcons.eye,
  Icons.remove_red_eye_outlined: GlassIcons.eye,
  Icons.visibility_off: GlassIcons.eyeOff,
  Icons.visibility_off_outlined: GlassIcons.eyeOff,
  Icons.photo_camera: GlassIcons.camera,
  Icons.photo_camera_outlined: GlassIcons.camera,
  Icons.camera_alt: GlassIcons.camera,
  Icons.camera_alt_outlined: GlassIcons.camera,
  Icons.add_a_photo: GlassIcons.camera,
  Icons.add_a_photo_outlined: GlassIcons.camera,
  Icons.drag_indicator: GlassIcons.grip,
  Icons.drag_indicator_outlined: GlassIcons.grip,
  Icons.drag_handle: GlassIcons.grip,
  Icons.drag_handle_outlined: GlassIcons.grip,
  Icons.arrow_forward: GlassIcons.forward,
  Icons.arrow_forward_outlined: GlassIcons.forward,
  Icons.east: GlassIcons.forward,
  Icons.east_outlined: GlassIcons.forward,
};

/// Контурный значок «Стекла».
///
/// Принимает либо имя из макета ([GlassGlyph.new]), либо значок Material
/// ([GlassGlyph.of]) — тогда берётся его контурная пара из макета, а если пары
/// нет, рисуется сам значок Material. Так экраны переходят на контурные значки
/// заменой `Icon(` на `GlassGlyph.of(` без смены вызовов.
class GlassGlyph extends Icon {
  const GlassGlyph(
    GlassIcons this.glyph, {
    super.key,
    super.size,
    super.color,
    this.strokeWidth = 2,
  }) : super(null);

  /// Наследник [Icon], поэтому `find.byIcon` и темы значков видят его как
  /// обычный значок.
  const GlassGlyph.of(
    super.icon, {
    super.key,
    super.size,
    super.color,
    this.strokeWidth = 2,
  }) : glyph = null;

  final GlassIcons? glyph;
  final double strokeWidth;

  /// Есть ли у значка Material контурная пара в макете.
  static GlassIcons? pairOf(IconData icon) => _fromMaterial[icon];

  static String _hex(Color c) {
    final int v = c.toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final IconThemeData theme = IconTheme.of(context);
    final double s = size ?? theme.size ?? 24;
    final Color c = color ?? theme.color ?? const Color(0xFF171717);
    final GlassIcons? g = glyph ?? _fromMaterial[icon];
    if (g == null) {
      return Icon(icon, size: s, color: c);
    }
    final String svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
        'stroke="${_hex(c)}" stroke-opacity="${c.a.toStringAsFixed(3)}" '
        'stroke-width="$strokeWidth" stroke-linecap="round" '
        'stroke-linejoin="round">${_paths[g]}</svg>';
    return ExcludeSemantics(
      child: SizedBox(
        width: s,
        height: s,
        child: SvgPicture.string(svg, width: s, height: s),
      ),
    );
  }
}
