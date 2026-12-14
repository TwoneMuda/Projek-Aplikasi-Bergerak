abstract final class Routes {
  static const home = '/home';
  static const itemDetail = '/items/:id';

  static String item(int id) => '/items/$id';
}
