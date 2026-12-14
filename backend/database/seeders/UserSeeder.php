<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        $password = Hash::make('password123');

        // 3 akun default demo (ID 1–3: 1 admin, 1 hrd, 1 karyawan)
        $defaults = [
            [
                'id' => 1,
                'name' => 'Jane Cooper',
                'username' => 'admin',
                'email' => 'admin@lookin.com',
                'role' => 'admin',
                'employee_id' => 'ADM-001',
                'phone' => '081298765430',
                'division' => 'Manajemen',
                'position' => 'Administrator',
                'address' => 'Jl. Sudirman No. 45, Jakarta Pusat',
                'gender' => 'Perempuan',
                'birth_date' => '1995-04-12',
                'joined_date' => '2020-06-25',
                'shift_time' => '08:00:00 - 17:00:00',
                'branch' => 'Jakarta',
            ],
            [
                'id' => 2,
                'name' => 'HRD LookIn',
                'username' => 'hrd',
                'email' => 'hrd@lookin.com',
                'role' => 'hrd',
                'employee_id' => 'HR-001',
                'phone' => '081122334455',
                'division' => 'Human Resources',
                'position' => 'HR Manager',
                'address' => 'Jakarta Selatan',
                'gender' => 'Perempuan',
                'birth_date' => '1992-05-14',
                'joined_date' => '2021-01-10',
                'shift_time' => '08:00:00 - 17:00:00',
                'branch' => 'Jakarta',
            ],
            [
                'id' => 3,
                'name' => 'Karyawan Demo',
                'username' => 'karyawan',
                'email' => 'karyawan@lookin.com',
                'role' => 'karyawan',
                'employee_id' => 'K-000',
                'phone' => '081345678900',
                'division' => 'Divisi Operasional',
                'position' => 'Staff Operasional',
                'address' => 'Yogyakarta',
                'gender' => 'Laki-Laki',
                'birth_date' => '1999-01-15',
                'joined_date' => '2023-01-10',
                'shift_time' => '08:00:00 - 17:00:00',
                'branch' => 'Yogyakarta',
            ],
        ];

        // 9 karyawan dataset wajah (ID 4–12, sinkron dengan dataset/processed)
        $employees = [
            [
                'id' => 4,
                'name' => 'Lintang',
                'username' => 'lintang',
                'email' => 'lintang@lookin.com',
                'employee_id' => 'K-001',
                'phone' => '081200000004',
                'division' => 'Divisi IT',
                'position' => 'Software Engineer',
                'address' => 'Yogyakarta',
                'gender' => 'Perempuan',
                'birth_date' => '1999-03-10',
                'joined_date' => '2023-02-01',
                'is_face_registered' => true,
            ],
            [
                'id' => 5,
                'name' => 'Azhara',
                'username' => 'azhara',
                'email' => 'azhara@lookin.com',
                'employee_id' => 'K-002',
                'phone' => '081200000005',
                'division' => 'Divisi Desain',
                'position' => 'UI/UX Designer',
                'address' => 'Yogyakarta',
                'gender' => 'Perempuan',
                'birth_date' => '2000-04-12',
                'joined_date' => '2023-02-15',
                'is_face_registered' => true,
            ],
            [
                'id' => 6,
                'name' => 'Ika',
                'username' => 'ika',
                'email' => 'ika@lookin.com',
                'employee_id' => 'K-003',
                'phone' => '081200000006',
                'division' => 'Divisi Keuangan',
                'position' => 'Akuntan',
                'address' => 'Sleman',
                'gender' => 'Perempuan',
                'birth_date' => '1998-06-20',
                'joined_date' => '2022-08-01',
                'is_face_registered' => true,
            ],
            [
                'id' => 7,
                'name' => 'Azzah',
                'username' => 'azzah',
                'email' => 'azzah@lookin.com',
                'employee_id' => 'K-004',
                'phone' => '081200000007',
                'division' => 'Divisi Marketing',
                'position' => 'Content Creator',
                'address' => 'Bantul',
                'gender' => 'Perempuan',
                'birth_date' => '2000-08-05',
                'joined_date' => '2023-03-01',
                'is_face_registered' => true,
            ],
            [
                'id' => 8,
                'name' => 'Fajar',
                'username' => 'fajar',
                'email' => 'fajar@lookin.com',
                'employee_id' => 'K-005',
                'phone' => '081200000008',
                'division' => 'Divisi IT',
                'position' => 'Backend Developer',
                'address' => 'Solo',
                'gender' => 'Laki-Laki',
                'birth_date' => '1998-05-18',
                'joined_date' => '2022-05-10',
                'is_face_registered' => true,
            ],
            [
                'id' => 9,
                'name' => 'Elang',
                'username' => 'elang',
                'email' => 'elang@lookin.com',
                'employee_id' => 'K-006',
                'phone' => '081200000009',
                'division' => 'Divisi Operasional',
                'position' => 'Staff Operasional',
                'address' => 'Semarang',
                'gender' => 'Laki-Laki',
                'birth_date' => '1999-07-15',
                'joined_date' => '2022-06-15',
                'is_face_registered' => true,
            ],
            [
                'id' => 10,
                'name' => 'Khanza',
                'username' => 'khanza',
                'email' => 'khanza@lookin.com',
                'employee_id' => 'K-007',
                'phone' => '081200000010',
                'division' => 'Divisi Desain',
                'position' => 'Graphic Designer',
                'address' => 'Yogyakarta',
                'gender' => 'Perempuan',
                'birth_date' => '2000-02-18',
                'joined_date' => '2023-01-10',
                'is_face_registered' => true,
            ],
            [
                'id' => 11,
                'name' => 'Faudan',
                'username' => 'faudan',
                'email' => 'faudan@lookin.com',
                'employee_id' => 'K-008',
                'phone' => '081200000011',
                'division' => 'Divisi Marketing',
                'position' => 'SEO Specialist',
                'address' => 'Yogyakarta',
                'gender' => 'Laki-Laki',
                'birth_date' => '1996-04-12',
                'joined_date' => '2022-01-20',
                'is_face_registered' => true,
            ],
            [
                'id' => 12,
                'name' => 'Nallenaya Ilham Putra',
                'username' => 'Nallenaya',
                'email' => 'nallepoetra2809@gmail.com',
                'employee_id' => 'K-009',
                'phone' => '081200000012',
                'division' => 'Divisi IT',
                'position' => 'Programmer',
                'address' => 'Yogyakarta',
                'gender' => 'Laki-Laki',
                'birth_date' => '1997-11-20',
                'joined_date' => '2021-08-01',
                'face_depan' => 'faces/pQoD29IeXRk2RURLhOFWKcfJ6TUinuoz2u9r4GQ7.jpg',
                'face_samping_kiri' => 'faces/Z78RQhrwPW8KyqhBQqdWRO7YoU6Uddgy28Jljexr.jpg',
                'face_samping_kanan' => 'faces/p1Gdb7ZkwGkAZrM7Cenu6BEqoGxByhJhD1fSk3oA.jpg',
                'face_menunduk' => 'faces/NYBdnwO6LJnVVmy39JtBYrn0Hw8CMy0NKO7oBUS1.jpg',
                'face_menengadah' => 'faces/6jVX469DF9Q3ADB0beTboSTBUSpvB9Tastu07LeQ.jpg',
                'is_face_registered' => true,
            ],
        ];

        User::unguarded(function () use ($defaults, $employees, $password): void {
            foreach ($defaults as $row) {
                User::updateOrCreate(
                    ['username' => $row['username']],
                    [
                        ...$row,
                        'password' => $password,
                        'is_active' => true,
                    ]
                );
            }

            foreach ($employees as $row) {
                User::updateOrCreate(
                    ['username' => $row['username']],
                    [
                        ...$row,
                        'password' => $password,
                        'role' => 'karyawan',
                        'is_active' => true,
                        'shift_time' => '08:00:00 - 17:00:00',
                        'branch' => 'Kantor Yogyakarta',
                        'face_enrolled_at' => now(),
                    ]
                );
            }
        });
    }
}
