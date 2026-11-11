<?php

use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Web Routes
|--------------------------------------------------------------------------
*/

// Redirect root '/' langsung ke aplikasi mobile Flutter
Route::get('/', function () {
    return redirect('/app/?v=kiko_v3');
});

// Route Aplikasi Mobile Flutter Web (Production Build)
Route::get('/app/{any?}', function () {
    $indexPath = public_path('app/index.html');
    if (file_exists($indexPath)) {
        return response()->file($indexPath, [
            'Content-Type' => 'text/html; charset=UTF-8',
            'Cache-Control' => 'no-store, no-cache, must-revalidate, max-age=0',
            'Pragma' => 'no-cache',
            'Expires' => '0',
        ]);
    }
    return response('Aplikasi sedang dalam proses kompilasi.', 404);
})->where('any', '.*');
