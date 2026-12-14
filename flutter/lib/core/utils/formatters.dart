import 'package:intl/intl.dart';

String formatDate(DateTime date) {
  return DateFormat('d MMM yyyy', 'id_ID').format(date);
}
