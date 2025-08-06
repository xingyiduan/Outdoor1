下面我将设计一套核心数据模型，涵盖了AllTrails的主要功能，并对关键部分进行了解释。

---

### 设计理念

1.  **核心实体优先**: 以`用户(User)`和`路线(Trail)`为绝对核心，所有其他数据都围绕它们展开。
2.  **清晰的关系**: 明确定义一对一、一对多、多对多的关系，便于数据库查询和ORM建模。
3.  **可扩展性**: 为未来的功能（如社交、离线地图、实时路况）预留空间。
4.  **AI友好**: 字段命名清晰、无歧义，并附上注释，便于AI理解意图。
5.  **地理数据**: 特别关注地理空间数据（点、线）的存储，这是徒步App的命脉。

---

### 核心数据模型

我们将定义以下几个核心表：

1.  `users` - 用户表
2.  `trails` - 路线表
3.  `trail_geometries` - 路线地理数据表
4.  `reviews` - 评论和评分表
5.  `photos` - 照片表
6.  `activities` - 用户活动记录表 (用户自己记录的徒步)
7.  `lists` - 自定义收藏列表
8.  `tags` - 标签表 (用于路线分类，如“狗狗友好”、“有瀑布”)
9.  `trail_tags` - 路线与标签的关联表 (多对多)
10. `list_items` - 列表与路线的关联表 (多对多)

---

### 表结构详解

#### 1. `users` - 用户表

存储所有用户的基础信息。

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `UUID` / `BIGINT` | **主键 (PK)**, 推荐使用UUID |
| `username` | `VARCHAR(50)` | 用户名，唯一、索引 |
| `email` | `VARCHAR(255)` | 邮箱，唯一、索引 |
| `password_hash` | `VARCHAR(255)` | 加密后的密码 |
| `full_name` | `VARCHAR(100)` | 真实姓名或昵称，可为空 |
| `bio` | `TEXT` | 个人简介，可为空 |
| `profile_picture_url` | `VARCHAR(512)` | 头像图片URL |
| `location` | `VARCHAR(100)` | 用户所在地，如 "北京, 中国"，可为空 |
| `created_at` | `TIMESTAMP` | 创建时间 |
| `updated_at` | `TIMESTAMP` | 最后更新时间 |

#### 2. `trails` - 路线表

所有徒步路线的核心信息。这是最重要、最中心的表之一。

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `UUID` / `BIGINT` | **主键 (PK)** |
| `name` | `VARCHAR(255)` | 路线名称，如 "香山红叶观赏路线" |
| `description` | `TEXT` | 路线的详细描述 |
| `location_text` | `VARCHAR(255)` | 地理位置的文本描述，如 "北京市海淀区香山公园" |
| `length_km` | `DECIMAL(8, 2)` | 路线总长度（公里） |
| `elevation_gain_m` | `INTEGER` | 累计海拔爬升（米） |
| `estimated_duration_min`| `INTEGER` | 预计耗时（分钟） |
| `difficulty` | `ENUM('easy', 'moderate', 'hard')` | 难度等级 (易、中、难) |
| `average_rating` | `DECIMAL(3, 2)` | 平均评分 (1.00-5.00)，通过`reviews`表聚合计算，可冗余 |
| `rating_count` | `INTEGER` | 评分总数，通过`reviews`表聚合计算，可冗余 |
| `is_verified` | `BOOLEAN` | 是否为官方认证/验证过的路线，默认为`false` |
| `created_by_user_id`| `UUID` / `BIGINT` | **外键 (FK) -> users.id**，创建者，可为空（若是官方创建） |
| `created_at` | `TIMESTAMP` | 创建时间 |
| `updated_at` | `TIMESTAMP` | 最后更新时间 |

#### 3. `trail_geometries` - 路线地理数据表

专门存储路线的地理空间数据，与`trails`表一对一关联。分离存储可以提升查询性能。

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **trail_id** | `UUID` / `BIGINT` | **主键 (PK)** & **外键 (FK) -> trails.id** |
| `route_line` | `GEOGRAPHY(LINESTRING)` | **核心！** 路线的地理轨迹（WGS84坐标系）。需使用PostGIS扩展。|
| `start_point`| `GEOGRAPHY(POINT)` | 起点的地理坐标，用于地图快速定位。可从`route_line`中提取。|
| `waypoints` | `JSONB` | 关键路标点，如 `[{"lat": 39.9, "lng": 116.3, "name": "山顶观景台"}]` |

#### 4. `reviews` - 评论和评分表

用户对路线的评价。

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `UUID` / `BIGINT` | **主键 (PK)** |
| `trail_id` | `UUID` / `BIGINT` | **外键 (FK) -> trails.id** |
| `user_id` | `UUID` / `BIGINT` | **外键 (FK) -> users.id** |
| `rating` | `INTEGER` | 评分 (1-5) |
| `comment` | `TEXT` | 评论内容，可为空 |
| `activity_date` | `DATE` | 用户实际进行徒步的日期 |
| `created_at` | `TIMESTAMP` | 创建时间 |
| `updated_at` | `TIMESTAMP` | 更新时间 |
| *约束* | `UNIQUE(trail_id, user_id)` | 一个用户对一条路线只能评论一次 |

#### 5. `photos` - 照片表

用户为路线上传的照片。

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `UUID` / `BIGINT` | **主键 (PK)** |
| `trail_id` | `UUID` / `BIGINT` | **外键 (FK) -> trails.id** |
| `user_id` | `UUID` / `BIGINT` | **外键 (FK) -> users.id** |
| `review_id` | `UUID` / `BIGINT` | **外键 (FK) -> reviews.id**，关联到特定评论，可为空 |
| `activity_id`| `UUID` / `BIGINT` | **外键 (FK) -> activities.id**，关联到特定活动，可为空 |
| `url` | `VARCHAR(512)` | 图片的URL（通常存储在S3等对象存储服务） |
| `caption` | `VARCHAR(255)` | 图片描述，可为空 |
| `uploaded_at` | `TIMESTAMP` | 上传时间 |

#### 6. `activities` - 用户活动记录表

用户使用App记录的个人徒步活动。

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `UUID` / `BIGINT` | **主键 (PK)** |
| `user_id` | `UUID` / `BIGINT` | **外键 (FK) -> users.id** |
| `trail_id` | `UUID` / `BIGINT` | **外键 (FK) -> trails.id**，如果是在已知路线上活动，则关联。可为空（自由探索）|
| `recorded_path`| `GEOGRAPHY(LINESTRING)` | 用户实际记录的GPS轨迹 |
| `start_time` | `TIMESTAMP` | 活动开始时间 |
| `end_time` | `TIMESTAMP` | 活动结束时间 |
| `duration_seconds`| `INTEGER` | 总时长（秒） |
| `distance_km`| `DECIMAL(8, 2)` | 总距离（公里） |
| `elevation_gain_m`| `INTEGER` | 总爬升（米） |
| `notes` | `TEXT` | 个人笔记，可为空 |
| `privacy_level`| `ENUM('public', 'followers_only', 'private')` | 隐私设置 |
| `created_at` | `TIMESTAMP` | 记录创建时间 |

#### 7. `tags` 和 `trail_tags` (多对多)

用于给路线打标签，实现强大的筛选功能。

**`tags` 表**

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `INTEGER` | **主键 (PK)** |
| `name` | `VARCHAR(50)` | 标签名，如 "狗狗友好", "瀑布", "山顶风景", "适合儿童" |
| `slug` | `VARCHAR(50)` | 用于URL和查询的别名，如 "dog-friendly"，唯一 |
| `category`| `VARCHAR(50)` | 标签分类，如 "特色", "活动类型", "适合人群" |

**`trail_tags` 关联表**

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **trail_id** | `UUID` / `BIGINT` | **主键 & 外键 (FK) -> trails.id** |
| **tag_id** | `INTEGER` | **主键 & 外键 (FK) -> tags.id** |

#### 8. `lists` 和 `list_items` (多对多)

用户可以创建自己的路线收藏夹，如“我的愿望清单”、“周末好去处”。

**`lists` 表**

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **id** | `UUID` / `BIGINT` | **主键 (PK)** |
| `user_id` | `UUID` / `BIGINT` | **外键 (FK) -> users.id**，列表创建者 |
| `name` | `VARCHAR(100)` | 列表名称 |
| `description`| `TEXT` | 列表描述，可为空 |
| `is_public`| `BOOLEAN` | 是否公开，默认为`false` |
| `created_at` | `TIMESTAMP` | 创建时间 |

**`list_items` 关联表**

| 字段名 | 数据类型 | 注释 |
| :--- | :--- | :--- |
| **list_id** | `UUID` / `BIGINT` | **主键 & 外键 (FK) -> lists.id** |
| **trail_id**| `UUID` / `BIGINT` | **主键 & 外键 (FK) -> trails.id** |
| `added_at`| `TIMESTAMP` | 添加时间 |

---

### 关系图 (ERD) 简述

```mermaid
erDiagram
    users {
        UUID id PK
        VARCHAR username
        VARCHAR email
        VARCHAR password_hash
    }

    trails {
        UUID id PK
        VARCHAR name
        TEXT description
        DECIMAL length_km
        INTEGER elevation_gain_m
        ENUM difficulty
        UUID created_by_user_id FK
    }

    trail_geometries {
        UUID trail_id PK, FK
        GEOGRAPHY route_line
        GEOGRAPHY start_point
    }

    reviews {
        UUID id PK
        UUID user_id FK
        UUID trail_id FK
        INTEGER rating
        TEXT comment
    }

    photos {
        UUID id PK
        UUID user_id FK
        UUID trail_id FK
        VARCHAR url
    }

    activities {
        UUID id PK
        UUID user_id FK
        UUID trail_id FK
        GEOGRAPHY recorded_path
    }

    tags {
        INTEGER id PK
        VARCHAR name
    }

    lists {
        UUID id PK
        UUID user_id FK
        VARCHAR name
    }

    trail_tags {
        UUID trail_id PK, FK
        INTEGER tag_id PK, FK
    }

    list_items {
        UUID list_id PK, FK
        UUID trail_id PK, FK
    }

    users ||--o{ reviews : "writes"
    users ||--o{ photos : "uploads"
    users ||--o{ activities : "records"
    users ||--o{ lists : "creates"
    users ||--o{ trails : "creates"

    trails ||--o{ reviews : "has"
    trails ||--o{ photos : "has"
    trails |o--o{ activities : "is basis for"
    trails ||--|| trail_geometries : "has one"
    trails }o--o{ trail_tags : "has"
    trails }o--o{ list_items : "is in"

    tags ||--o{ trail_tags : "is assigned to"
    lists ||--o{ list_items : "contains"

```