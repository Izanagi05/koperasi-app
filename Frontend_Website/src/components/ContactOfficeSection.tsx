import React from 'react'
import { ScrollReveal } from './ScrollReveal'
import { COOPERATIVE_INFO } from '../constants/rules'
import { useApp } from '../context/AppContext'
import { LeafletMap } from './ui/LeafletMap'
import { MapPin, Clock, Phone, CheckCircle2, MessageCircle } from 'lucide-react'

export default function ContactOfficeSection() {
  const { cmsContent } = useApp()
  const rawContact = cmsContent?.contact || {
    address: COOPERATIVE_INFO.ADDRESS,
    phone: COOPERATIVE_INFO.PHONE,
    email: COOPERATIVE_INFO.EMAIL,
    operatingHours: COOPERATIVE_INFO.OFFICE_HOURS,
  }

  // Bersihkan teks uji coba (misal: "cihuy...") agar tampilan resmi selalu bersih
  const cleanAddress = (rawContact.address || COOPERATIVE_INFO.ADDRESS)
    .replace(/\s*cihuy+[^\n\r]*/gi, '')
    .trim()

  const cleanMapAddress = (rawContact.mapAddress || rawContact.address || COOPERATIVE_INFO.ADDRESS)
    .replace(/\s*cihuy+[^\n\r]*/gi, '')
    .trim()

  const contactData = {
    ...rawContact,
    address: cleanAddress,
    mapAddress: cleanMapAddress,
  }

  return (
    <section id="kontak" className="py-24 px-6 bg-white text-stone-900 border-b border-stone-200">
      <div className="max-w-[1280px] mx-auto">
        
        {/* Section Header: Pill Badge + Heading matching Reference */}
        <div className="max-w-2xl mb-16">
          <ScrollReveal animation="fade-up">
            <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full border border-stone-300 bg-[#FAFAF8] text-xs font-semibold text-stone-700 tracking-wide mb-6 shadow-2xs">
              <span>( Kantor & Jam Layanan )</span>
            </div>
          </ScrollReveal>

          <ScrollReveal animation="fade-up" delay={100}>
            <h2 className="text-stone-950 font-black text-[clamp(2.2rem,4.4vw,3.6rem)] tracking-tight leading-[1.08] mb-4 uppercase">
              Kunjungi Kantor Resmi<br />
              <span className="text-emerald-800">Untuk Verifikasi & Konsultasi</span>
            </h2>
          </ScrollReveal>

          <ScrollReveal animation="fade-up" delay={200}>
            <p className="text-stone-600 text-base sm:text-lg leading-relaxed">
              Verifikasi keabsahan dokumen keanggotaan dan pembayaran Simpanan Pokok dilayani secara tatap muka oleh petugas resmi koperasi.
            </p>
          </ScrollReveal>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-stretch">
          
          {/* Left: 4 Info Cards (7 Cols) */}
          <div className="lg:col-span-7 grid grid-cols-1 sm:grid-cols-2 gap-5">
            {/* Card 1: Alamat Kantor */}
            <div className="bg-[#FAFAF8] p-6 sm:p-7 rounded-3xl border border-stone-200 flex flex-col justify-between shadow-2xs hover:border-[#09A46E]/40 transition-colors">
              <div>
                <div className="w-10 h-10 rounded-2xl bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center mb-4">
                  <MapPin className="w-5 h-5" />
                </div>
                <h3 className="font-extrabold text-stone-900 text-base mb-1.5">Kantor Pusat</h3>
                <p className="text-stone-600 text-xs sm:text-sm leading-relaxed">
                  {contactData.address}
                </p>
              </div>
              <div className="mt-5 pt-3.5 border-t border-stone-200 text-xs text-[#09A46E] font-bold">
                {contactData.mapTitle || 'Kantor Koperasi Peduli Buruh Migran'}
              </div>
            </div>

            {/* Card 2: Jam Operasional */}
            <div className="bg-[#FAFAF8] p-6 sm:p-7 rounded-3xl border border-stone-200 flex flex-col justify-between shadow-2xs hover:border-[#09A46E]/40 transition-colors">
              <div>
                <div className="w-10 h-10 rounded-2xl bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center mb-4">
                  <Clock className="w-5 h-5" />
                </div>
                <h3 className="font-extrabold text-stone-900 text-base mb-1.5">Jam Operasional</h3>
                <p className="text-stone-600 text-xs sm:text-sm leading-relaxed">
                  {contactData.operatingHours}
                </p>
              </div>
              <div className="mt-5 pt-3.5 border-t border-stone-200 text-xs text-amber-700 font-bold">
                * Tutup hari Minggu & libur nasional
              </div>
            </div>

            {/* Card 3: Telepon & Email */}
            <div className="bg-[#FAFAF8] p-6 sm:p-7 rounded-3xl border border-stone-200 flex flex-col justify-between shadow-2xs hover:border-[#09A46E]/40 transition-colors">
              <div>
                <div className="w-10 h-10 rounded-2xl bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center mb-4">
                  <Phone className="w-5 h-5" />
                </div>
                <h3 className="font-extrabold text-stone-900 text-base mb-1.5">Kontak Resmi</h3>
                <div className="space-y-1 text-xs sm:text-sm text-stone-600 leading-relaxed">
                  <p>Telp: <span className="font-bold text-stone-900">{contactData.phone}</span></p>
                  <p>Email: <span className="font-bold text-stone-900">{contactData.email}</span></p>
                </div>
              </div>
              <div className="mt-5 pt-3.5 border-t border-stone-200 text-xs text-[#09A46E] font-bold">
                Sekretariat Pengurus
              </div>
            </div>

            {/* Card 4: Dokumen yang Dibawa */}
            <div className="bg-[#FAFAF8] p-6 sm:p-7 rounded-3xl border border-stone-200 flex flex-col justify-between shadow-2xs hover:border-[#09A46E]/40 transition-colors">
              <div>
                <div className="w-10 h-10 rounded-2xl bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center mb-4">
                  <CheckCircle2 className="w-5 h-5" />
                </div>
                <h3 className="font-extrabold text-stone-900 text-base mb-1.5">Bawa Saat ke Kantor:</h3>
                <ul className="text-stone-600 text-xs sm:text-sm space-y-1.5 leading-relaxed">
                  <li className="flex items-center gap-2">
                    <span className="w-1.5 h-1.5 rounded-full bg-[#09A46E] shrink-0" />
                    <span>KTP Asli & Fotokopi 1 Lembar</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <span className="w-1.5 h-1.5 rounded-full bg-[#09A46E] shrink-0" />
                    <span>Bukti Nomor Akun Pendaftaran</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <span className="w-1.5 h-1.5 rounded-full bg-[#09A46E] shrink-0" />
                    <span>Simpanan Pokok Rp1.000.000</span>
                  </li>
                </ul>
              </div>
              <div className="mt-5 pt-3.5 border-t border-stone-200 text-xs text-[#09A46E] font-bold">
                Proses Verifikasi ± 15 Menit
              </div>
            </div>
          </div>

          {/* Right: Dark Card Helpdesk (5 Cols) */}
          <div className="lg:col-span-5 bg-stone-950 p-8 sm:p-10 rounded-3xl border border-stone-800 text-white flex flex-col justify-between shadow-2xl">
            <div>
              <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-950 border border-emerald-800 text-[10px] font-bold uppercase tracking-wider text-emerald-400 mb-6">
                <span>Sekretariat & Petugas</span>
              </div>
              <h3 className="text-2xl sm:text-3xl font-black mb-4 tracking-tight">
                Konsultasi & Layanan Anggota
              </h3>
              <p className="text-stone-300 text-sm leading-relaxed mb-6">
                Tim administrasi dan sekretaris koperasi siap menyambut kehadiran Anda untuk penandatanganan buku keanggotaan dan penerbitan kwitansi sah.
              </p>

              <div className="p-4 rounded-2xl bg-stone-900 border border-stone-800 space-y-3 mb-6">
                <div className="flex items-center gap-3">
                  <div className="w-7 h-7 rounded-full bg-emerald-950 text-emerald-400 flex items-center justify-center font-bold text-xs">
                    1
                  </div>
                  <div className="text-xs text-stone-200">
                    Pemeriksaan NIK & Kesesuaian Biodata
                  </div>
                </div>
                <div className="flex items-center gap-3">
                  <div className="w-7 h-7 rounded-full bg-emerald-950 text-emerald-400 flex items-center justify-center font-bold text-xs">
                    2
                  </div>
                  <div className="text-xs text-stone-200">
                    Penerimaan Simpanan Pokok & Terbit Tanda Terima
                  </div>
                </div>
                <div className="flex items-center gap-3">
                  <div className="w-7 h-7 rounded-full bg-emerald-950 text-emerald-400 flex items-center justify-center font-bold text-xs">
                    3
                  </div>
                  <div className="text-xs text-stone-200">
                    Aktivasi Akun & Akses Portal Anggota
                  </div>
                </div>
              </div>
            </div>

            <div className="pt-4 border-t border-stone-800">
              <a
                href={`https://wa.me/${(() => {
                  const raw = (contactData.whatsapp || contactData.phone || '081323850043').replace(/\D/g, '')
                  return raw.startsWith('0') ? '62' + raw.slice(1) : (raw.startsWith('62') ? raw : '62' + raw)
                })()}?text=${encodeURIComponent(
                  `Halo Sekretariat ${contactData.mapTitle || 'Koperasi Peduli Buruh Migran Indramayu'}, saya ingin bertanya mengenai layanan dan pendaftaran keanggotaan.`
                )}`}
                target="_blank"
                rel="noopener noreferrer"
                className="w-full inline-flex items-center justify-center gap-2.5 py-4 px-6 rounded-full font-bold text-sm bg-emerald-600 hover:bg-emerald-500 text-white transition-all shadow-md active:scale-[0.98]"
              >
                <MessageCircle className="w-4 h-4 shrink-0" />
                <span>WhatsApp Sekretariat Koperasi</span>
              </a>
            </div>
          </div>

        </div>

        {/* ─── PETA LOKASI LEAFLET INTERAKTIF (KONSISTENSI BENTO CARD) ─── */}
        <div className="mt-8">
          <ScrollReveal animation="fade-up" delay={250}>
            <div className="bg-[#FAFAF8] p-6 sm:p-8 rounded-3xl border border-stone-200 shadow-2xs">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 mb-5">
                <div>
                  <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-[#E8F7F1] border border-[#09A46E]/20 text-[10px] font-extrabold uppercase tracking-wider text-[#09A46E] mb-2">
                    <span className="w-1.5 h-1.5 rounded-full bg-[#09A46E]" />
                    <span>Titik Lokasi & Navigasi</span>
                  </div>
                  <h3 className="font-black text-stone-900 text-xl sm:text-2xl tracking-tight">
                    {contactData.mapTitle || 'Peta Lokasi Kantor Sekretariat Koperasi'}
                  </h3>
                  <p className="text-stone-500 text-xs sm:text-sm mt-1 max-w-2xl leading-relaxed">
                    {contactData.mapAddress || contactData.address}
                  </p>
                </div>

                <div className="flex items-center gap-2 shrink-0">
                  <a
                    href={`https://www.google.com/maps/dir/?api=1&destination=${contactData.latitude || -6.4633},${contactData.longitude || 108.4527}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-[#09A46E] hover:bg-[#078559] text-white text-xs font-bold transition-all shadow-xs active:scale-95"
                  >
                    <span>Buka Rute di Google Maps ↗</span>
                  </a>
                </div>
              </div>

              {/* Leaflet Map Canvas */}
              <LeafletMap
                latitude={contactData.latitude || -6.4633}
                longitude={contactData.longitude || 108.4527}
                zoom={contactData.zoom || 16}
                title={contactData.mapTitle || 'Kantor Koperasi Peduli Buruh Migran'}
                address={contactData.mapAddress || contactData.address}
                operatingHours={contactData.operatingHours}
                height="400px"
              />
            </div>
          </ScrollReveal>
        </div>

      </div>
    </section>
  )
}
