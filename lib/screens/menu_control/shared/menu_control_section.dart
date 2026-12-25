/// The areas of the Manage tab: what the kitchen sells.
///
/// The cafe's own settings — the service charge, delivery, opening hours and
/// whether orders are being taken — used to be here too. They moved to System
/// settings: this tab is the menu, that one is the cafe and its hardware.
///
/// С 25 дек 2026 этот экран — раздел «Меню» шторки, и последней вкладкой в
/// нём стоит [showcase] — «Витрина», прежняя вкладка «Меню» с выбором блюд
/// в корзину: её видит тот, кто видел её раньше. [halls] отсюда давно
/// недостижим — залы живут в «Управлении».
enum MenuControlSection { categories, extras, combos, halls, showcase }
