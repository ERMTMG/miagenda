-- migrate:up

UPDATE ma_users SET pass_hash = 'ff407608a151d16fde48d9f7d76e433d1a6976b008f57e6f0904c97e55f40402' WHERE user_name = 'Pepito González';
UPDATE ma_users SET pass_hash = 'b17c0ff31885ac1780779a9958c77c9e4d1cd27579ebe5b80efaa93a2346a6a5' WHERE user_name = 'Manuel Gutiérrez';
UPDATE ma_users SET pass_hash = '099e813c24a2873ba68ba35cb263b19246a5a995873566f35dca453f6637728c' WHERE user_name = 'Teresa Delgado';
UPDATE ma_users SET pass_hash = '3a7f83b69674b833f2a49c33c2b8f80f77a196aa2dfc38bb5b206ac9f1ab8610' WHERE user_name = 'María Martínez';

-- migrate:down

UPDATE ma_users SET pass_hash = '5b02f8c3bee36dd41f3912a23112eb7cf1ba369f6a42dd2458b5866d1bbc914d' WHERE user_name = 'Pepito González';
UPDATE ma_users SET pass_hash = '746cb07a67f076fcaabefa5cf07975c8c300e5423f693aa04ed1a0829e7b70de' WHERE user_name = 'Manuel Gutiérrez';
UPDATE ma_users SET pass_hash = '83416510899140945db4cb4c5bff51ec4608bff607f8d1aaad24c1fb10c761f5' WHERE user_name = 'Teresa Delgado';
UPDATE ma_users SET pass_hash = 'bb3a7b602082e4e686936bb45c7a294b09590d589a5994e051bf2a9af5fa7963' WHERE user_name = 'María Martínez';