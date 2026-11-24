/**
 * sholat.ts — klien untuk API jadwal shalat publik MyQuran.
 *
 * Berbeda dengan data keuangan dan kegiatan, waktu shalat tidak disimpan di
 * API Laravel masjid melainkan dihitung oleh layanan publik untuk kota kita.
 * Alamat, kode kota, dan bentuk respons disimpan di sini agar halaman tidak
 * menyusun URL sendiri.
 *
 * Tanggal yang dikirim harus tanggal Asia/Jakarta: antara 00.00 dan 07.00 WIB
 * tanggal UTC masih kemarin, sehingga jadwal yang salah yang tampil.
 */

export const SHOLAT_KOTA = import.meta.env.PUBLIC_SHOLAT_KOTA || "1301";

const SHOLAT_BASE_URL = "https://api.myquran.com/v1/sholat/jadwal";

export interface JadwalShalat {
  /** Nama kota dari API, misalnya "KOTA JAKARTA". */
  lokasi: string;
  daerah: string;
  /** Tanggal untuk pembaca manusia, misalnya "Senin, 30/11/2026". */
  tanggal: string;
  imsak: string;
  subuh: string;
  terbit: string;
  dhuha: string;
  dzuhur: string;
  ashar: string;
  maghrib: string;
  isya: string;
  /** Tanggal ISO yang dipakai untuk meminta data ke API. */
  date: string;
}

interface MyQuranRespons<T> {
  status: boolean;
  request: { path: string; keyword?: string };
  data: T;
}

function tanggalHariIniDiJakarta(): { tahun: number; bulan: number; hari: number } {
  const bagian = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Jakarta",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(new Date());
  const ambil = (jenis: Intl.DateTimeFormatPartTypes) =>
    Number(bagian.find((b) => b.type === jenis)?.value);
  return {
    tahun: ambil("year"),
    bulan: ambil("month"),
    hari: ambil("day"),
  };
}

/** Jadwal shalat hari ini untuk kota yang dikonfigurasi (default: Jakarta). */
export async function getJadwalShalat(): Promise<JadwalShalat> {
  const { tahun, bulan, hari } = tanggalHariIniDiJakarta();
  const kota = encodeURIComponent(SHOLAT_KOTA);
  const res = await fetch(`${SHOLAT_BASE_URL}/${kota}/${tahun}/${bulan}/${hari}`, {
    headers: { Accept: "application/json" },
  });
  if (!res.ok) {
    throw new Error(`MyQuran ${res.status} ${res.statusText} — jadwal shalat`);
  }

  const body = (await res.json()) as MyQuranRespons<{
    lokasi: string;
    daerah: string;
    jadwal: JadwalShalat;
  }>;
  if (!body.status || !body.data?.jadwal) {
    throw new Error("MyQuran: jadwal shalat tidak tersedia");
  }

  return {
    ...body.data.jadwal,
    lokasi: body.data.lokasi,
    daerah: body.data.daerah,
  };
}
