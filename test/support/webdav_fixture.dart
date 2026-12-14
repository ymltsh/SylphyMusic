import 'dart:convert';

String davRow(String href, {bool directory = false, int status = 200}) =>
    '<D:response><D:href>${const HtmlEscape().convert(href)}</D:href><D:propstat><D:prop>'
    '<D:resourcetype>${directory ? '<D:collection/>' : ''}</D:resourcetype>'
    '<D:getcontentlength>10240</D:getcontentlength><D:getetag>"v1"</D:getetag>'
    '<D:getlastmodified>Mon, 26 Oct 2026 00:00:00 GMT</D:getlastmodified>'
    '</D:prop><D:status>HTTP/1.1 $status Fixture</D:status></D:propstat></D:response>';
String davXml(List<String> rows) =>
    '<D:multistatus xmlns:D="DAV:">${rows.join()}</D:multistatus>';
