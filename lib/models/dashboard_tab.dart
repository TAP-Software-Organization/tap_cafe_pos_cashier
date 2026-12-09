enum DashboardTab {
  summary,
  reports,
  menu,
  orders,
  // «Гости»: справочник филиала, он же питает подсказки в заказе.
  guests,
  stock,
  settings,
  printers,
  staff,
  promotions,
  debts,
  // «На проверке»: скидки, отмены, закрытые без оплаты — для админа.
  review,
  // «Бухгалтерия»: расходы, прибыль, зарплата — с бокса, без интернета.
  accounting,
}
