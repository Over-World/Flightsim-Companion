import 'dart:convert';

/// One CIFP line in X-Plane's 1101 format (made-up procedures).
String cifpLine(
  String kind,
  int seq,
  String routeType,
  String ident,
  String transition,
  String fix, {
  String region = 'ED',
  String section = 'P',
  String sub = 'C',
  String desc = 'E   ',
  String turn = ' ',
  String pt = 'TF',
  String altDesc = ' ',
  String alt1 = '',
  String alt2 = '',
  String speedDesc = ' ',
  String speed = '',
  String course = '',
  String dist = '',
}) {
  final f = List.filled(38, ' ');
  f[0] = seq.toString().padLeft(3, '0');
  f[1] = routeType;
  f[2] = ident;
  f[3] = transition;
  f[4] = fix;
  f[5] = region;
  f[6] = section;
  f[7] = sub;
  f[8] = desc;
  f[9] = turn;
  f[11] = pt;
  f[20] = course;
  f[21] = dist;
  f[22] = altDesc;
  f[23] = alt1;
  f[24] = alt2;
  f[26] = speedDesc;
  f[27] = speed;
  return '$kind:${f.join(',')};';
}

/// EDFZ (destination of the fixture flight): STAR TESTA1Z with a transition,
/// ILS Z 26 with transition and missed approach.
final edfzCifp = [
  cifpLine(
    'STAR',
    10,
    '1',
    'TESTA1Z',
    'NORDO',
    'NORDO',
    pt: 'IF',
    alt1: 'FL100',
    altDesc: '-',
  ),
  cifpLine('STAR', 20, '1', 'TESTA1Z', 'NORDO', 'TESTA'),
  cifpLine(
    'STAR',
    10,
    '2',
    'TESTA1Z',
    ' ',
    'TESTA',
    pt: 'IF',
    altDesc: 'B',
    alt1: 'FL090',
    alt2: '06000',
    speedDesc: '-',
    speed: '250',
  ),
  cifpLine(
    'STAR',
    20,
    '2',
    'TESTA1Z',
    ' ',
    'ZF500',
    alt1: '05000',
    altDesc: '+',
  ),
  cifpLine('STAR', 10, '3', 'TESTB1Z', 'RW08', 'TESTB', pt: 'IF'),
  cifpLine(
    'APPCH',
    10,
    'A',
    'I26Z',
    'ZF500',
    'ZF500',
    pt: 'IF',
    desc: 'E  A',
    altDesc: '+',
    alt1: '05000',
  ),
  cifpLine(
    'APPCH',
    20,
    'A',
    'I26Z',
    'ZF500',
    'ZF510',
    desc: 'E  B',
    altDesc: '+',
    alt1: '04000',
    speedDesc: '-',
    speed: '220',
  ),
  cifpLine(
    'APPCH',
    10,
    'I',
    'I26Z',
    ' ',
    'ZF510',
    pt: 'IF',
    desc: 'E  B',
    altDesc: '+',
    alt1: '04000',
  ),
  cifpLine(
    'APPCH',
    20,
    'I',
    'I26Z',
    ' ',
    'ZF520',
    pt: 'CF',
    desc: 'E  F',
    alt1: '03000',
    course: '2600',
    dist: '0050',
  ),
  cifpLine(
    'APPCH',
    30,
    'I',
    'I26Z',
    ' ',
    'RW26',
    sub: 'G',
    desc: 'G  M',
    alt1: '00575',
  ),
  cifpLine(
    'APPCH',
    40,
    'I',
    'I26Z',
    ' ',
    '',
    pt: 'CA',
    desc: '  M ',
    course: '2600',
    altDesc: '+',
    alt1: '02000',
  ),
  cifpLine('APPCH', 50, 'I', 'I26Z', ' ', 'TESTA', pt: 'DF', turn: 'R'),
  cifpLine(
    'APPCH',
    60,
    'I',
    'I26Z',
    ' ',
    'TESTA',
    pt: 'HM',
    turn: 'R',
    alt1: '05000',
  ),
  'RWY:RW26,     ,      ,00525, ,IEZZ,3,   ;N49580000,E008090000,0000;',
].join('\n');

/// EDFE: SID TESTD1E from runway 26, ending at FFM (also in the route).
final edfeCifp = [
  cifpLine('SID', 10, '1', 'TESTD1E', 'RW26', 'RW26', sub: 'G', pt: 'IF'),
  cifpLine(
    'SID',
    20,
    '1',
    'TESTD1E',
    'RW26',
    '',
    pt: 'VA',
    course: '2640',
    altDesc: '+',
    alt1: '01000',
  ),
  cifpLine(
    'SID',
    30,
    '1',
    'TESTD1E',
    'RW26',
    'EF100',
    pt: 'DF',
    turn: 'R',
    speedDesc: '-',
    speed: '180',
  ),
  cifpLine('SID', 10, '2', 'TESTD1E', ' ', 'EF100', pt: 'IF'),
  cifpLine(
    'SID',
    20,
    '2',
    'TESTD1E',
    ' ',
    'FFM',
    section: 'D',
    sub: ' ',
    altDesc: '+',
    alt1: '03000',
  ),
  cifpLine('SID', 10, '1', 'TESTE1E', 'RW08', 'EF200', pt: 'IF'),
].join('\n');

/// What `tool/procedure_server.py` answers.
String procedureBody(String icao) => jsonEncode({
  'airport': icao,
  'airac': '2611',
  'source': 'default',
  'cifp': icao == 'EDFZ' ? edfzCifp : edfeCifp,
  'fixes': icao == 'EDFZ'
      ? {
          'NORDO/ED': [50.30, 8.30],
          'TESTA/ED': [50.15, 8.25],
          'ZF500/ED': [50.05, 8.30],
          'ZF510/ED': [50.00, 8.26],
          'ZF520/ED': [49.98, 8.20],
          'RW26': [49.9667, 8.15],
        }
      : {
          'EF100/ED': [49.95, 8.58],
          'FFM/ED': [50.0536, 8.6372],
          'EF200/ED': [49.97, 8.70],
        },
});
