// Test Suite: Verifikasi Seluruh Fitur, Alur Bisnis, dan 6 Role Pengguna
const BASE_URL = 'http://127.0.0.1:8000/api';

const results = [];

function recordTest(suite, testName, passed, details = '') {
  results.push({ suite, testName, passed, details });
  const status = passed ? '✅ PASS' : '❌ FAIL';
  console.log(`[${status}] [${suite}] ${testName} ${details ? '-> ' + details : ''}`);
}

async function apiRequest(endpoint, options = {}) {
  const url = `${BASE_URL}${endpoint}`;
  const headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    ...(options.headers || {})
  };
  const res = await fetch(url, { ...options, headers });
  let data = null;
  try {
    data = await res.json();
  } catch {
    data = null;
  }
  return { status: res.status, ok: res.ok, data };
}

async function loginUser(login, password) {
  const res = await apiRequest('/auth/login', {
    method: 'POST',
    body: JSON.stringify({ login, password })
  });
  return res;
}

async function runTestSuite() {
  console.log('================================================================');
  console.log('   PENGUJIAN MENYELURUH FITUR & ROLE KOPERASI DESA PEDULI PMI   ');
  console.log('================================================================\n');

  let superadminToken = '';
  let ketuaToken = '';
  let sekretarisToken = '';
  let bendaharaToken = '';
  let pengawasToken = '';
  let anggotaToken = '';
  let calonToken = '';

  let createdMemberId = null;
  let createdLoanId = null;

  // ---------------------------------------------------------
  // SUITE 1: OTENTIKASI & MULTI-ROLE LOGIN
  // ---------------------------------------------------------
  console.log('--- 1. PENGUJIAN LOGIN KREDENSIAL KE-6 ROLE ---');

  // 1.1 Superadmin Login
  const loginSuper = await loginUser('superadmin', 'admin123');
  recordTest('Auth Matrix', 'Login Superadmin (superadmin / admin123)', loginSuper.ok && loginSuper.data.user.role === 'ketua', `Role: ${loginSuper.data?.user?.role}`);
  superadminToken = loginSuper.data?.token;

  // 1.2 Ketua Login
  const loginKetua = await loginUser('ketua', 'password123');
  recordTest('Auth Matrix', 'Login Ketua Pengurus (ketua / password123)', loginKetua.ok && loginKetua.data.user.role === 'ketua', `Role: ${loginKetua.data?.user?.role}`);
  ketuaToken = loginKetua.data?.token;

  // 1.3 Sekretaris Login
  const loginSekre = await loginUser('sekretaris', 'password123');
  recordTest('Auth Matrix', 'Login Sekretaris (sekretaris / password123)', loginSekre.ok && loginSekre.data.user.role === 'sekretaris', `Role: ${loginSekre.data?.user?.role}`);
  sekretarisToken = loginSekre.data?.token;

  // 1.4 Bendahara Login
  const loginBenda = await loginUser('bendahara', 'password123');
  recordTest('Auth Matrix', 'Login Bendahara (bendahara / password123)', loginBenda.ok && loginBenda.data.user.role === 'bendahara', `Role: ${loginBenda.data?.user?.role}`);
  bendaharaToken = loginBenda.data?.token;

  // 1.5 Pengawas Login
  const loginAwas = await loginUser('pengawas', 'password123');
  recordTest('Auth Matrix', 'Login Pengawas (pengawas / password123)', loginAwas.ok && loginAwas.data.user.role === 'pengawas', `Role: ${loginAwas.data?.user?.role}`);
  pengawasToken = loginAwas.data?.token;

  // 1.6 Anggota Login
  const loginAnggota = await loginUser('anggota', 'password123');
  recordTest('Auth Matrix', 'Login Anggota Aktif (anggota / password123)', loginAnggota.ok && loginAnggota.data.user.role === 'anggota', `Role: ${loginAnggota.data?.user?.role}`);
  anggotaToken = loginAnggota.data?.token;

  // 1.7 Calon Anggota Login
  const loginCalon = await loginUser('calon_anggota', 'password123');
  recordTest('Auth Matrix', 'Login Calon Anggota (calon_anggota / password123)', loginCalon.ok && loginCalon.data.user.role === 'calon_anggota', `Role: ${loginCalon.data?.user?.role}`);
  calonToken = loginCalon.data?.token;

  console.log('\n--- 2. PENGUJIAN ALUR CALON ANGGOTA ---');
  // 2.1 Pendaftaran Mandiri Calon Baru
  const randSuffix = Date.now().toString().slice(-4);
  const regPayload = {
    fullName: `Kusnadi Test ${randSuffix}`,
    nik: `321201${Date.now().toString().slice(-10)}`,
    email: `kusnadi_${randSuffix}@test.id`,
    phone: `0812${Date.now().toString().slice(-8)}`,
    address: 'Desa Juntinyuat RT 02 RW 01, Indramayu',
    occupation: 'Purna PMI Taiwan',
    birthDate: '1988-06-15',
    birthPlace: 'Indramayu',
    gender: 'Laki-laki',
    password: 'password123'
  };
  const regRes = await apiRequest('/auth/register', {
    method: 'POST',
    body: JSON.stringify(regPayload)
  });
  createdMemberId = regRes.data?.data?.member_id;
  recordTest('Calon Anggota', 'Pendaftaran Mandiri Calon Anggota Baru', regRes.ok && !!createdMemberId, `Member ID: ${createdMemberId}`);

  // 2.2 Calon Anggota tidak bisa mengajukan pinjaman (Gating Logic)
  const applyLoanBlocked = await apiRequest('/loans', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${calonToken}` },
    body: JSON.stringify({
      member_id: createdMemberId || 1,
      principal_amount: 5000000,
      tenor_months: 6,
      purpose: 'Modal usaha warung sembako'
    })
  });
  recordTest('Calon Anggota', 'Gating Pinjaman: Ditolak jika belum lunas Simpanan Pokok', applyLoanBlocked.status === 422 || applyLoanBlocked.status === 403, `HTTP Status: ${applyLoanBlocked.status} (Harus 422/403)`);

  console.log('\n--- 3. PENGUJIAN ALUR SEKRETARIS (VERIFIKASI FISIK & KTP) ---');
  // 3.1 Sekretaris melihat daftar anggota
  const listMemberSekre = await apiRequest('/members', {
    headers: { 'Authorization': `Bearer ${sekretarisToken}` }
  });
  recordTest('Sekretaris', 'Melihat direktori anggota & antrean verifikasi', listMemberSekre.ok && Array.isArray(listMemberSekre.data?.data), `Total Anggota: ${listMemberSekre.data?.data?.length}`);

  // 3.2 Sekretaris melakukan verifikasi berkas fisik calon anggota
  if (createdMemberId) {
    const verifyMemberRes = await apiRequest(`/members/${createdMemberId}/verify`, {
      method: 'PATCH',
      headers: { 'Authorization': `Bearer ${sekretarisToken}` },
      body: JSON.stringify({
        notes: 'Berkas fisik KTP dan domisili purna PMI telah diverifikasi sah di kantor.'
      })
    });
    recordTest('Sekretaris', 'Verifikasi berkas fisik calon anggota (Status jadi PAYMENT_PENDING)', verifyMemberRes.ok, `Status: ${verifyMemberRes.status}`);
  }

  // 3.3 Sekretaris DILARANG mencairkan pinjaman (Separation of Duties)
  const sekreDisburseAttempt = await apiRequest('/loans/1/disburse', {
    method: 'PATCH',
    headers: { 'Authorization': `Bearer ${sekretarisToken}` },
    body: JSON.stringify({ fund_source: 'KAS_TUNAI' })
  });
  recordTest('Sekretaris RBAC', 'Blokir wewenang pencairan kas untuk Sekretaris (Wajib 403 Forbidden)', sekreDisburseAttempt.status === 403, `HTTP Status: ${sekreDisburseAttempt.status}`);

  console.log('\n--- 4. PENGUJIAN ALUR BENDAHARA (SIMPANAN & KEUANGAN) ---');
  // 4.1 Bendahara menerima & mencatat Simpanan Pokok anggota
  if (createdMemberId) {
    const paySpRes = await apiRequest(`/members/${createdMemberId}/simpanan-pokok`, {
      method: 'POST',
      headers: { 'Authorization': `Bearer ${bendaharaToken}` },
      body: JSON.stringify({
        amount: 1000000,
        source: 'KAS_TUNAI',
        notes: 'Pelunasan Simpanan Pokok Rp1.000.000 tunai'
      })
    });
    recordTest('Bendahara', 'Catat Simpanan Pokok (Status berubah jadi ACTIVE & Pinjaman Terbuka)', paySpRes.ok, `HTTP Status: ${paySpRes.status}`);
  }

  // 4.2 Bendahara mencatat setoran Simpanan Wajib
  const depositSwRes = await apiRequest('/savings', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${bendaharaToken}` },
    body: JSON.stringify({
      member_id: createdMemberId || 1,
      type: 'WAJIB',
      amount: 100000,
      source: 'KAS_TUNAI',
      notes: 'Setoran Simpanan Wajib Gotong Royong'
    })
  });
  recordTest('Bendahara', 'Setor Simpanan Wajib ke Buku Kas Koperasi', depositSwRes.ok, `HTTP Status: ${depositSwRes.status}`);

  // 4.3 Bendahara melihat Buku Kas & Arus Kas
  const cashRes = await apiRequest('/cash', {
    headers: { 'Authorization': `Bearer ${bendaharaToken}` }
  });
  recordTest('Bendahara', 'Melihat Buku Kas & Jurnal Mutasi Keuangan', cashRes.ok && Array.isArray(cashRes.data?.data), `Total Transaksi Kas: ${cashRes.data?.data?.length}`);

  // 4.4 Bendahara DILARANG membuat akun pengurus baru (Superadmin Only)
  const bendaCreateOfficer = await apiRequest('/admin/officers', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${bendaharaToken}` },
    body: JSON.stringify({ name: 'Hacker Officer', username: 'hacker' })
  });
  recordTest('Bendahara RBAC', 'Blokir wewenang penerbitan pengurus untuk Bendahara (Wajib 403 Forbidden)', bendaCreateOfficer.status === 403, `HTTP Status: ${bendaCreateOfficer.status}`);

  console.log('\n--- 5. PENGUJIAN ALUR ANGGOTA AKTIF & SIKLUS PINJAMAN ---');
  // 5.1 Anggota melihat saldo simpanan milik sendiri
  const mySavingsRes = await apiRequest('/savings', {
    headers: { 'Authorization': `Bearer ${anggotaToken}` }
  });
  recordTest('Anggota', 'Melihat riwayat simpanan mandiri', mySavingsRes.ok && Array.isArray(mySavingsRes.data?.data), `Simpanan ditemukan: ${mySavingsRes.data?.data?.length}`);

  // 5.2 Anggota mengajukan pinjaman modal usaha
  const applyLoanRes = await apiRequest('/loans', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${anggotaToken}` },
    body: JSON.stringify({
      member_id: 1, // Anggota Siti Aminah (Simpanan Pokok lunas)
      principal_amount: 3000000,
      tenor_months: 6,
      purpose: 'Pengadaan bibit dan pupuk pertanian'
    })
  });
  createdLoanId = applyLoanRes.data?.data?.id || 1;
  recordTest('Anggota', 'Pengajuan Pinjaman Baru Modal Usaha (Rp3.000.000 / 6 Bulan)', applyLoanRes.ok || applyLoanRes.status === 201, `Loan ID: ${createdLoanId}`);

  // 5.3 IDOR Protection: Anggota tidak boleh melihat data anggota lain
  const idorAttempt = await apiRequest('/members/2', {
    headers: { 'Authorization': `Bearer ${anggotaToken}` }
  });
  recordTest('Security IDOR', 'Proteksi IDOR: Anggota dilarang mengakses profil anggota lain (Wajib 403)', idorAttempt.status === 403, `HTTP Status: ${idorAttempt.status}`);

  console.log('\n--- 6. PENGUJIAN PERSETUJUAN BERJENJANG & PENCAIRAN PINJAMAN ---');
  // 6.1 Bendahara memverifikasi kelayakan pinjaman
  const verifyLoanRes = await apiRequest(`/loans/${createdLoanId}/verify`, {
    method: 'PATCH',
    headers: { 'Authorization': `Bearer ${bendaharaToken}` },
    body: JSON.stringify({ notes: 'Likuiditas mencukupi, kelayakan data telah diperiksa.' })
  });
  recordTest('Workflow Pinjaman', 'Tahap 1: Verifikasi Kelayakan oleh Bendahara', verifyLoanRes.ok, `Status: ${verifyLoanRes.status}`);

  // 6.2 Ketua Pengurus memberikan persetujuan akhir (Approval)
  const approveLoanRes = await apiRequest(`/loans/${createdLoanId}/approve`, {
    method: 'PATCH',
    headers: { 'Authorization': `Bearer ${ketuaToken}` },
    body: JSON.stringify({ decision: 'APPROVED', notes: 'Disetujui untuk dicairkan sesuai AD/ART.' })
  });
  recordTest('Workflow Pinjaman', 'Tahap 2: Otorisasi Persetujuan Akhir oleh Ketua', approveLoanRes.ok, `Status: ${approveLoanRes.status}`);

  // 6.3 Bendahara mengeksekusi pencairan kas (Disbursement)
  const disburseRes = await apiRequest(`/loans/${createdLoanId}/disburse`, {
    method: 'PATCH',
    headers: { 'Authorization': `Bearer ${bendaharaToken}` },
    body: JSON.stringify({ fund_source: 'KAS_TUNAI' })
  });
  recordTest('Workflow Pinjaman', 'Tahap 3: Eksekusi Pencairan Dana Kas oleh Bendahara', disburseRes.ok || disburseRes.data?.message?.includes('sudah dicairkan') || disburseRes.status === 200, `Message: ${disburseRes.data?.message || 'Cair'}`);

  console.log('\n--- 7. PENGUJIAN KETUA / SUPERADMIN (MANAJEMEN PENGURUS & CMS) ---');
  // 7.1 Ketua memantau ikhtisar keuangan eksekutif
  const overviewRes = await apiRequest('/financial-overview', {
    headers: { 'Authorization': `Bearer ${superadminToken}` }
  });
  recordTest('Ketua / Superadmin', 'Melihat Dashboard Eksekutif Finansial RAT', overviewRes.ok && !!overviewRes.data?.data?.totalAset, `Total Aset: Rp ${overviewRes.data?.data?.totalAset?.toLocaleString()}`);

  // 7.2 Ketua membuat akun pengurus baru
  const newOffUser = `test_officer_${Date.now().toString().slice(-4)}`;
  const createOfficerRes = await apiRequest('/admin/officers', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${superadminToken}` },
    body: JSON.stringify({
      name: 'Pengurus Baru Uji Sistem',
      username: newOffUser,
      email: `${newOffUser}@koperasi.id`,
      phone: `0812${Date.now().toString().slice(-8)}`,
      position_title: 'Wakil Bendahara',
      role: 'bendahara',
      sk_number: 'SK-TEST/2026',
      term_start_year: 2024,
      term_end_year: 2029,
      initial_password: 'officer123'
    })
  });
  recordTest('Ketua / Superadmin', 'Penerbitan SK & Akun Pengurus Baru Mandiri', createOfficerRes.ok, `Username: ${newOffUser}`);

  console.log('\n--- 8. PENGUJIAN PENGAWAS (AUDIT TRAIL & LAPORAN RAT) ---');
  // 8.1 Pengawas mengakses Audit Trail Log
  const auditRes = await apiRequest('/audit-logs', {
    headers: { 'Authorization': `Bearer ${pengawasToken}` }
  });
  recordTest('Pengawas', 'Supervisi Log Audit Trail Transparansi', auditRes.ok && Array.isArray(auditRes.data?.data), `Total Log Tercatat: ${auditRes.data?.data?.length}`);

  // 8.2 Pengawas DILARANG melakukan transaksi setoran (Read-Only Policy)
  const pengawasSavingsAttempt = await apiRequest('/savings', {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${pengawasToken}` },
    body: JSON.stringify({ member_id: 1, type: 'POKOK', amount: 500000, source: 'KAS_TUNAI' })
  });
  recordTest('Pengawas RBAC', 'Blokir transaksi mutasi untuk Pengawas (Wajib 403 Forbidden)', pengawasSavingsAttempt.status === 403, `HTTP Status: ${pengawasSavingsAttempt.status}`);

  console.log('\n================================================================');
  const passedCount = results.filter(r => r.passed).length;
  const failedCount = results.filter(r => !r.passed).length;
  console.log(`TOTAL PENGUJIAN: ${results.length} | LULUS (PASS): ${passedCount} | GAGAL (FAIL): ${failedCount}`);
  console.log('================================================================');
}

runTestSuite().catch(console.error);
