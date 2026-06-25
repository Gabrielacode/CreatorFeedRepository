import 'package:flutter/material.dart';
import 'package:eatshots_video_player/eatshots_video_player.dart';

void main() {
  runApp(const EatshotsTestApp());
}

class EatshotsTestApp extends StatelessWidget {
  const EatshotsTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eatshots Feed Test',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const ShortFeedScreen(),
    );
  }
}

class ShortFeedScreen extends StatefulWidget {
  const ShortFeedScreen({super.key});

  @override
  State<ShortFeedScreen> createState() => _ShortFeedScreenState();
}

class _ShortFeedScreenState extends State<ShortFeedScreen> {
  // 1. A reliable list of 4K / HD sample videos for testing.
  final List<String> _videoUrls = [
    'https://www.papytane.com/mp4/airelles.mp4',
    'https://www.papytane.com/mp4/boiteame.mp4',
    'https://www.papytane.com/mp4/arnaudin.mp4',
    'https://www.papytane.com/mp4/celuiqui.mp4',
    'https://www.papytane.com/mp4/chevress.mp4',
    'https://www.papytane.com/mp4/chamaran.mp4',
    'https://www.papytane.com/mp4/passerel.mp4',
    'https://www.papytane.com/mp4/plustard.mp4',
  ];

  // final List<String> _videoUrls = [
  //   // Official Flutter API Test Videos
  //   'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
  //   'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
  //   // W3C Standard Test Videos
  //   'https://media.w3.org/2010/05/sintel/trailer.mp4',
  //   'https://media.w3.org/2010/05/bunny/trailer.mp4',
  //   'https://www.w3schools.com/html/mov_bbb.mp4',
  // ];

  // 2. The brain of the operation: The Native Pool Manager
  late EatshotsVideoPlayerPoolManager _poolManager;

  @override
  void initState() {
    super.initState();

    // Initialize the pool with your full list of URLs.
    // This tells the native side to prepare the aggressive prefetchers.
    _poolManager = EatshotsVideoPlayerPoolManager(urls: _videoUrls);


    // Set the initial index so it aggressively loads the first video
    // and pre-warms the second one in the background.
    _poolManager.updateActiveIndex(0);

  }

  @override
  void dispose() {
    // This entirely replaces your manual dispose loops. It flushes the
    // native buffers and destroys the C++ decoders safely.
    _poolManager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        scrollDirection: Axis.vertical,
        itemCount: _videoUrls.length,
        // The magic happens here: Notice there are no Futures or awaits!
        onPageChanged: (index) {
          setState(() {
            // This instantly reorganizes the internal 3-player pool.
            // Idle decoders have their URLs swapped out under the hood.
            _poolManager.updateActiveIndex(index);
          });
        },
        itemBuilder: (context, index) {
          final url = _videoUrls[index];

          // Ask the pool if it currently has a hardware decoder assigned to this URL.
          // Because of the 3-player rule, videos outside of (Current, Prev, Next) will return null.
          final controller = _poolManager.getControllerForUrl(url);

          // If null, it means the video is safely dormant and out of memory.
          // Show a fast-loading placeholder or thumbnail.
          if (controller == null) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white30),
            );
          }

          // If we have a controller, listen to its native state.
          return ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, child) {

              // If the C++ layer hasn't parsed the first 500ms chunk yet, show loader.
              if (!value.isInitialized) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.pinkAccent),
                );
              }

              // The video is locked and loaded. Let's make it look like TikTok.
              return Stack(
                fit: StackFit.expand,
                children: [
                  // The actual hardware-accelerated video surface
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: value.size.width,
                      height: value.size.height,
                      child: EatshotsVideoPlayer(controller: controller),
                    ),
                  ),

                  // Optional: A UI overlay so you can visually confirm indices
                  Positioned(
                    bottom: 40,
                    left: 20,
                    child: Text(
                      "Video #${index + 1}\nState: ${value.isPlaying ? 'Playing' : 'Paused'}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                      ),
                    ),
                  )
                ],
              );
            },
          );
        },
      ),
    );
  }
}