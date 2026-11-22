// Paginación del backend v3 (02-convenciones-de-la-api.md):
// - Por página: `{ data, total, page, limit }` (mis compras y mis ventas: 20
//   por página; tickets de soporte: 50; máx. 100).
// - Por cursor: `{ data, nextCursor }` (scroll infinito).

/// Página de resultados `{ data, total, page, limit }`.
class Paged<T> {
  const Paged({required this.data, required this.total, required this.page, required this.limit});

  final List<T> data;
  final int total;
  final int page;
  final int limit;

  bool get hasMore => page * limit < total;
  int get nextPage => page + 1;

  /// Une con la página siguiente (scroll infinito).
  Paged<T> append(Paged<T> next) => Paged(data: [...data, ...next.data], total: next.total, page: next.page, limit: limit);
}

/// Tamaños de página por defecto del backend.
abstract final class PageSizes {
  static const orders = 20;
  static const tickets = 50;
  static const max = 100;
}

/// Mock: corta una lista completa como lo haría el backend.
Paged<T> paginate<T>(List<T> all, {int page = 1, int limit = PageSizes.orders}) {
  final safeLimit = limit.clamp(1, PageSizes.max);
  final start = (page - 1) * safeLimit;
  final data = start >= all.length ? <T>[] : all.sublist(start, (start + safeLimit).clamp(0, all.length));
  return Paged(data: data, total: all.length, page: page, limit: safeLimit);
}

/// Mock: las páginas 1..[pages] juntas (lo que el front ya cargó).
Paged<T> loadedPages<T>(List<T> all, {required int pages, int limit = PageSizes.orders}) {
  final p = paginate(all, page: 1, limit: limit * pages);
  return Paged(data: p.data, total: all.length, page: pages, limit: limit);
}
