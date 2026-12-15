abstract final class Routes {
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const itemDetail = '/items/:id';

  static String item(int id) => '/items/$id';
}
