<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use App\Models\CmsBranding;
use App\Models\CmsHero;
use App\Models\CmsAbout;
use App\Models\CmsService;
use App\Models\CmsGalleryActivity;
use App\Models\CmsContactInfo;
use App\Models\CmsFaq;
use App\Models\Officer;

class CmsPublicController extends Controller
{
    public const CACHE_KEY = 'cms_public_content';
    public const CACHE_TTL_SECONDS = 86400; // 24 jam, dibust otomatis saat pengurus update

    /**
     * Dapatkan bundle lengkap data CMS publik untuk landing page (dengan high-performance caching)
     */
    public function getContent()
    {
        $data = Cache::remember(self::CACHE_KEY, self::CACHE_TTL_SECONDS, function () {
            $branding = CmsBranding::first();
            $hero = CmsHero::where('is_active', true)->first();
            $about = CmsAbout::with(['missions' => function ($q) {
                $q->where('is_active', true)->orderBy('mission_order', 'asc');
            }])->where('is_active', true)->first();

            $officers = Officer::where('is_public_displayed', true)
                ->where('status', 'ACTIVE')
                ->orderBy('display_order', 'asc')
                ->get();

            $services = CmsService::where('is_active', true)
                ->orderBy('order_index', 'asc')
                ->orderBy('code', 'asc')
                ->get()
                ->sortBy('code', SORT_NATURAL)
                ->values();

            $gallery = CmsGalleryActivity::where('is_active', true)
                ->orderBy('order_index', 'asc')
                ->get();

            $contact = CmsContactInfo::where('is_active', true)->first();
            $faqs = CmsFaq::where('is_active', true)
                ->orderBy('order_index', 'asc')
                ->get();

            return [
                'logoUrl' => $branding ? $branding->logo_url : '/assets/logo.png',
                'siteTitle' => $branding ? $branding->site_title : 'Koperasi Buruh Migran',
                'tagline' => $branding ? $branding->tagline : 'Peduli Buruh Migran Indramayu',
                'hero' => $hero ? [
                    'badge' => $hero->badge,
                    'titleLine1' => $hero->title_line1,
                    'titleHighlight' => $hero->title_highlight,
                    'titleLine2' => $hero->title_line2,
                    'description' => $hero->description,
                    'ctaText' => $hero->cta_text,
                    'imageUrl' => $hero->image_url,
                    'memberCountBadge' => $hero->member_count_badge,
                    'taglineBadge' => $hero->tagline_badge,
                ] : null,
                'about' => $about ? [
                    'badge' => $about->badge,
                    'headline' => $about->headline,
                    'description' => $about->description,
                    'imageUrl' => $about->image_url,
                    'imageCaption' => $about->image_caption,
                    'legalNumber' => $about->legal_number,
                    'legalDate' => $about->legal_date,
                    'jurisdiction' => $about->jurisdiction,
                    'foundationPrinciple' => $about->foundation_principle,
                    'vision' => $about->vision,
                    'missions' => $about->missions->map(function ($m) {
                        return [
                            'id' => (string) $m->id,
                            'num' => $m->num_label,
                            'title' => $m->title,
                            'desc' => $m->description,
                            'tag' => $m->tag,
                        ];
                    }),
                ] : null,
                'officers' => $officers->map(function ($o) {
                    return [
                        'id' => (string) $o->id,
                        'fullName' => $o->user ? $o->user->name : $o->position_title,
                        'positionTitle' => $o->position_title,
                        'role' => $o->role,
                        'roleTag' => $o->role_tag,
                        'avatarUrl' => $o->avatar_url,
                        'duty' => $o->duty,
                        'skNumber' => $o->sk_number,
                        'termStartYear' => $o->term_start_year,
                        'termEndYear' => $o->term_end_year,
                        'badgeColor' => $o->badge_color,
                        'displayOrder' => $o->display_order,
                    ];
                }),
                'services' => $services->map(function ($s) {
                    return [
                        'id' => (string) $s->id,
                        'code' => $s->code,
                        'tag' => $s->tag,
                        'title' => $s->title,
                        'desc' => $s->description,
                        'points' => $s->points ?: [],
                        'footerNote' => $s->footer_note,
                    ];
                }),
                'gallery' => $gallery->map(function ($g) {
                    return [
                        'id' => (string) $g->id,
                        'title' => $g->title,
                        'category' => $g->category,
                        'date' => $g->date,
                        'location' => $g->location,
                        'imageUrl' => $g->image_url,
                        'description' => $g->description,
                        'isFeatured' => $g->is_featured,
                    ];
                }),
                'contact' => $contact ? [
                    'address' => $contact->address,
                    'phone' => $contact->phone,
                    'whatsapp' => $contact->whatsapp,
                    'email' => $contact->email,
                    'operatingHours' => $contact->operating_hours,
                    'googleMapsUrl' => $contact->google_maps_url,
                    'latitude' => $contact->latitude ? (float) $contact->latitude : -6.4633,
                    'longitude' => $contact->longitude ? (float) $contact->longitude : 108.4527,
                    'zoom' => $contact->zoom ?: 16,
                    'mapTitle' => $contact->map_title ?: 'Peta Lokasi Kantor Sekretariat Koperasi',
                    'mapAddress' => $contact->map_address ?: $contact->address,
                ] : null,
                'faqs' => $faqs->map(function ($f) {
                    return [
                        'id' => (string) $f->id,
                        'question' => $f->question,
                        'answer' => $f->answer,
                    ];
                }),
            ];
        });

        return response()->json([
            'success' => true,
            'data' => $data,
        ]);
    }

    /**
     * Helper invalidasi cache CMS saat pengurus mengubah konten
     */
    public static function clearCache(): void
    {
        Cache::forget(self::CACHE_KEY);
    }
}
