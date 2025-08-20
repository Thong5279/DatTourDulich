// // // import 'package:flutter/material.dart';
// // // import 'package:flutter_spinkit/flutter_spinkit.dart';

// // // class LoadingPage extends StatelessWidget {
// // //   const LoadingPage({super.key});

// // // //Tạo hiệu ứng loading
// // //   @override
// // //   Widget build(BuildContext context) {
// // //     return const Center(
// // //         child: Stack(
// // //       alignment: Alignment.center,
// // //       children: [
// // //         Image(
// // //           image: NetworkImage(
// // //               'https://res.cloudinary.com/dstmvkve6/image/upload/v1750434827/icon_3_jslldl.jpg'),
// // //           height: 100,
// // //         ),
// // //         SpinKitDualRing(
// // //           color: Colors.orange,
// // //           size: 130,
// // //         ),
// // //       ],
// // //     ));
// // //   }
// // // }

// // //https://res.cloudinary.com/dstmvkve6/image/upload/v1750438477/icon_5_qtsdbk.jpg
// // //https://res.cloudinary.com/dstmvkve6/image/upload/v1750434828/icon_4_vvcrlq.png

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:cached_network_image/cached_network_image.dart';

// KHÔNG CẦN import 'package:google_fonts/google_fonts.dart'; nữa

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({Key? key}) : super(key: key);

  final String imageUrl =
      'https://res.cloudinary.com/dstmvkve6/image/upload/v1750434827/icon_3_jslldl.jpg';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // Widget để bo tròn các góc của hình ảnh
            ClipRRect(
              borderRadius: BorderRadius.circular(25.0),
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                width: 150.0,
                height: 150.0,
                fit: BoxFit.cover,
                placeholder: (context, url) => const SpinKitFadingCircle(
                  color: Colors.white,
                  size: 50.0,
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 50,
                ),
              ),
            ),
            const SizedBox(height: 40.0),

            // Hiệu ứng loading chính
            const SpinKitThreeBounce(
              color: Colors.white,
              size: 40.0,
            ),
            const SizedBox(height: 20.0),

            // Dòng chữ thông báo sử dụng font mặc định (Roboto của Flutter hoặc font mặc định BeVietnamPro được cài đặt ở file main.dart)
            Text(
              'Đang tải dữ liệu...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
