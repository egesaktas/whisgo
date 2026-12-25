/// Yapılan çinkoları bulur.
///
/// [completed]: kapanan karelerin sıra numaraları (0'dan başlar).
/// [gridSize]: kartın boyutu, 3 ya da 4.
///
/// Yatay ya da dikey bir sıradaki bütün kareler kapandıysa çinko olur.
/// Sonuç, çinkoların adlarıdır: 'row_0' ilk satır, 'col_2' üçüncü sütun.
Set<String> findCinkos(Set<int> completed, int gridSize) {
  final cinkos = <String>{};

  for (var i = 0; i < gridSize; i++) {
    var rowDone = true;
    var colDone = true;

    for (var j = 0; j < gridSize; j++) {
      if (!completed.contains(i * gridSize + j)) rowDone = false;
      if (!completed.contains(j * gridSize + i)) colDone = false;
    }

    if (rowDone) cinkos.add('row_$i');
    if (colDone) cinkos.add('col_$i');
  }

  return cinkos;
}
