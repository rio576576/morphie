import 'morphie_artwork_performance_test.dart' as artwork;
import 'morphie_lyrics_performance_test.dart' as lyrics;
import 'morphie_rendering_performance_test.dart' as rendering;
import 'morphie_screens_performance_test.dart' as screens;
import 'performance_probe.dart';

void main() {
  PerformanceTestBinding.ensureInitialized();
  rendering.main();
  screens.main();
  artwork.main();
  lyrics.main();
}
