@extends('layouts.admin')

@section('title', 'Pengaturan Sesi Absen · LookIn')

@section('styles')
<style>
    .page-title {
        font-size: 22px;
        font-weight: 700;
        color: #1E293B;
        margin-bottom: 8px;
    }

    .page-subtitle {
        font-size: 14px;
        color: #64748B;
        margin-bottom: 24px;
    }

    .session-card {
        background: #FFFFFF;
        border-radius: var(--radius-lg);
        border: 1.5px solid #0080FF;
        padding: 36px;
        box-shadow: var(--shadow-sm);
        max-width: 960px;
    }

    .rules-preview-grid {
        display: grid;
        grid-template-columns: repeat(2, 1fr);
        gap: 16px;
        margin-bottom: 28px;
    }

    .rule-pill {
        background: #F4F9FF;
        border: 1px solid #C4D9EC;
        border-radius: var(--radius-md);
        padding: 16px 20px;
    }

    .rule-pill-label {
        font-size: 12px;
        font-weight: 700;
        text-transform: uppercase;
        letter-spacing: 0.4px;
        color: #0080FF;
        margin-bottom: 6px;
    }

    .rule-pill-time {
        font-size: 20px;
        font-weight: 800;
        color: #1E293B;
        margin-bottom: 4px;
    }

    .rule-pill-note {
        font-size: 13px;
        color: #475569;
    }

    .form-grid-2 {
        display: grid;
        grid-template-columns: 1fr 1fr;
        gap: 20px 28px;
        margin-bottom: 24px;
    }

    .form-group {
        display: flex;
        flex-direction: column;
        gap: 8px;
    }

    .form-group.full-width {
        grid-column: span 2;
    }

    .form-label {
        font-size: 14px;
        font-weight: 600;
        color: #334155;
    }

    .form-hint {
        font-size: 12px;
        color: #64748B;
    }

    .form-input {
        background: #F1F5F9;
        border: 1px solid #CBD5E1;
        border-radius: var(--radius-sm);
        padding: 12px 16px;
        font-size: 14px;
        font-family: inherit;
        color: #1E293B;
        outline: none;
        transition: all 0.2s ease;
    }

    .form-input:focus {
        background: #FFFFFF;
        border-color: var(--primary);
        box-shadow: 0 0 0 3px rgba(0, 128, 255, 0.12);
    }

    .section-divider {
        border: none;
        border-top: 1px solid #E2E8F0;
        margin: 24px 0;
    }

    .section-heading {
        font-size: 15px;
        font-weight: 700;
        color: #1E293B;
        margin-bottom: 14px;
    }

    .btn-save {
        background: var(--primary);
        color: #FFFFFF;
        padding: 12px 32px;
        border-radius: var(--radius-sm);
        border: none;
        font-size: 14px;
        font-weight: 700;
        cursor: pointer;
        font-family: inherit;
    }

    .btn-save:hover {
        background: #006ee0;
    }

    @media (max-width: 720px) {
        .rules-preview-grid,
        .form-grid-2 {
            grid-template-columns: 1fr;
        }
        .form-group.full-width {
            grid-column: span 1;
        }
    }
</style>
@endsection

@section('content')
    <h1 class="page-title">Pengaturan Sesi Waktu Absen</h1>
    <p class="page-subtitle">
        Tentukan rentang jam absen masuk (tepat waktu vs telat) dan absen keluar (normal vs lembur).
    </p>

    <div class="session-card">
        <div class="rules-preview-grid">
            <div class="rule-pill">
                <div class="rule-pill-label">Sesi Absen Masuk</div>
                <div class="rule-pill-time">
                    {{ $session->shortTime('check_in_start') }} - {{ $session->shortTime('check_in_end') }}
                </div>
                <div class="rule-pill-note">
                    Absen masuk setelah pukul <strong>{{ $session->shortTime('check_in_end') }}</strong> otomatis dicatat <strong>Telat</strong>.
                </div>
            </div>

            <div class="rule-pill">
                <div class="rule-pill-label">Sesi Absen Keluar</div>
                <div class="rule-pill-time">
                    {{ $session->shortTime('check_out_start') }} - {{ $session->shortTime('check_out_end') }}
                </div>
                <div class="rule-pill-note">
                    Absen keluar di luar rentang (lewat pukul <strong>{{ $session->shortTime('check_out_end') }}</strong>) dihitung <strong>Lembur</strong>.
                </div>
            </div>
        </div>

        <form method="POST" action="{{ route('admin.sessions.update') }}">
            @csrf
            @method('PUT')

            <div class="form-grid-2">
                <div class="form-group full-width">
                    <label class="form-label" for="sessionName">Nama Sesi</label>
                    <input
                        id="sessionName"
                        type="text"
                        name="name"
                        class="form-input"
                        value="{{ old('name', $session->name) }}"
                        required
                    >
                </div>
            </div>

            <hr class="section-divider">
            <div class="section-heading">Waktu Absen Masuk</div>

            <div class="form-grid-2">
                <div class="form-group">
                    <label class="form-label" for="checkInStart">Jam Mulai Absen Masuk</label>
                    <input
                        id="checkInStart"
                        type="time"
                        name="check_in_start"
                        class="form-input"
                        value="{{ old('check_in_start', $session->shortTime('check_in_start')) }}"
                        required
                    >
                    <span class="form-hint">Contoh: 07:00</span>
                </div>

                <div class="form-group">
                    <label class="form-label" for="checkInEnd">Batas Akhir Masuk (Lewat = Telat)</label>
                    <input
                        id="checkInEnd"
                        type="time"
                        name="check_in_end"
                        class="form-input"
                        value="{{ old('check_in_end', $session->shortTime('check_in_end')) }}"
                        required
                    >
                    <span class="form-hint">Contoh: 08:00 (lewat dari jam ini dihitung Telat)</span>
                </div>
            </div>

            <hr class="section-divider">
            <div class="section-heading">Waktu Absen Keluar</div>

            <div class="form-grid-2">
                <div class="form-group">
                    <label class="form-label" for="checkOutStart">Jam Mulai Absen Keluar</label>
                    <input
                        id="checkOutStart"
                        type="time"
                        name="check_out_start"
                        class="form-input"
                        value="{{ old('check_out_start', $session->shortTime('check_out_start')) }}"
                        required
                    >
                    <span class="form-hint">Contoh: 16:00</span>
                </div>

                <div class="form-group">
                    <label class="form-label" for="checkOutEnd">Batas Akhir Keluar (Lewat = Lembur)</label>
                    <input
                        id="checkOutEnd"
                        type="time"
                        name="check_out_end"
                        class="form-input"
                        value="{{ old('check_out_end', $session->shortTime('check_out_end')) }}"
                        required
                    >
                    <span class="form-hint">Contoh: 17:00 (lewat dari jam ini dihitung Lembur)</span>
                </div>
            </div>

            <button type="submit" class="btn-save">
                Simpan Pengaturan Sesi
            </button>
        </form>
    </div>
@endsection
