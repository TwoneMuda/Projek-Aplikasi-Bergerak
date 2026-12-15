abstract final class Routes {
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const itemDetail = '/items/:id';
  static const myReports = '/reports';
  static const newReport = '/reports/new';
  static const myClaims = '/claims';
  static const claimForm = '/items/:id/claim';
  static const itemClaims = '/items/:id/claims';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';
  static const changePassword = '/profile/password';

  static String item(int id) => '/items/$id';
  static String claim(int id) => '/items/$id/claim';
  static String itemClaimsFor(int id) => '/items/$id/claims';
}
