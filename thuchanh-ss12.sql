CREATE DATABASE db_thuchanh;
USE db_thuchanh;
CREATE TABLE Users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

CREATE TABLE Comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES Posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

CREATE TABLE Friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending','accepted')),
    PRIMARY KEY (user_id, friend_id),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    CHECK (user_id != friend_id)
);

CREATE TABLE Likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES Posts(post_id) ON DELETE CASCADE
);

-- INDEX TỐI ƯU HÓA

CREATE INDEX idx_post_created_at ON Posts(created_at);

-- VIEWS

-- Hồ sơ người dùng an toàn
CREATE VIEW vw_UserInfo AS
SELECT user_id, username, email, created_at
FROM Users;

-- Báo cáo tương tác bài viết
CREATE VIEW vw_PostStatistics AS
SELECT 
    p.post_id,
    p.content,
    u.username AS author,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM Posts p
LEFT JOIN Users u ON p.user_id = u.user_id
LEFT JOIN Likes l ON p.post_id = l.post_id
LEFT JOIN Comments c ON p.post_id = c.post_id
GROUP BY p.post_id, p.content, u.username;

-- STORED PROCEDURES

-- Đăng ký người dùng mới
DELIMITER //
CREATE PROCEDURE sp_AddUser(IN in_username VARCHAR(50), IN in_password VARCHAR(255), IN in_email VARCHAR(100))
BEGIN
    IF EXISTS (SELECT 1 FROM Users WHERE email = in_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO Users(username, password, email) VALUES (in_username, in_password, in_email);
    END IF;
END //
DELIMITER ;

-- Đăng bài viết mới
DELIMITER //
CREATE PROCEDURE sp_CreatePost(IN in_user_id INT, IN in_content TEXT, OUT out_post_id INT)
BEGIN
    INSERT INTO Posts(user_id, content) VALUES (in_user_id, in_content);
    SET out_post_id = LAST_INSERT_ID();
END //
DELIMITER ;

-- Lấy danh sách bạn bè phân trang
DELIMITER //
CREATE PROCEDURE sp_GetFriends(IN in_user_id INT, IN in_limit INT, IN in_offset INT)
BEGIN
    SELECT u.username, u.email
    FROM Friends f
    JOIN Users u ON f.friend_id = u.user_id
    WHERE f.user_id = in_user_id AND f.status = 'accepted'
    LIMIT in_limit OFFSET in_offset;
END //
DELIMITER ;
