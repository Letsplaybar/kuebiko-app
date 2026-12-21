import 'package:kuebiko_client/kuebiko_client.dart';

/// Books which are delivered as html document instead of an epub.
/// Each chapter is a <section data-title="..."> element in the body of the document.
abstract interface class HtmlBook implements Book {}
