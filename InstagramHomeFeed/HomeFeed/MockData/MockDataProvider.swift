import Foundation

struct MockDataProvider {

    static func generatePosts() -> [FeedPost] {
        let users = generateUsers()
        var posts: [FeedPost] = []

        let videoURLs = [
            "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
            "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4",
            "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4",
            "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4"
        ]

        let shortCaptions = [
            "Amazing sunset 🌅",
            "Best day ever ✨",
            "Living my best life 💫",
            "No filter needed 📸",
            "Weekend vibes 🎶",
            "Coffee first ☕️",
            "Golden hour 🌄",
            "Throwback Thursday 🔙",
            "Mood 💭",
            "Can't stop, won't stop 🚀",
            "Simply beautiful 🌸",
            "Chasing dreams 🌟"
        ]

        let longCaptions = [
            "Just spent the most incredible week exploring the hidden gems of this beautiful city. Every corner had something new to discover — from the vibrant street art to the cozy little cafes tucked away in narrow alleys. If you ever get the chance to visit, make sure you take the time to wander without a plan. That's where the real magic happens.\n\n#travel #wanderlust #explore #citylife #adventure #photography #travelgram #instatravel",
            "Cooking has always been my therapy. There's something so meditative about chopping vegetables, stirring sauces, and watching ingredients transform into a meal. Today I tried a new recipe that's been on my list for months and it turned out absolutely perfect. Swipe for the before and after!\n\n#foodie #homecooking #recipe #delicious #instafood #foodphotography #yummy #cooking",
            "Morning run along the coast with this incredible view. Started training for my first marathon three months ago and I'm already seeing huge improvements. The key is consistency — showing up even on the days when you don't feel like it.\n\n#running #marathon #fitness #motivation #coastalrun #morningrun #fitlife #runnersofinstagram",
            "Behind every successful project is a team that refuses to give up. So proud of what we've accomplished together this quarter. Late nights, early mornings, and countless brainstorming sessions — all worth it when you see the final result come together beautifully.\n\n#teamwork #success #hustle #startup #entrepreneurlife #business #motivation #goals",
            "Found this little bookshop on a side street and spent three hours getting lost in the shelves. There's nothing quite like the smell of old books and the thrill of finding a rare first edition. My collection is growing and my wallet is shrinking but honestly no regrets.\n\n#bookstagram #reading #bookshop #booklover #bibliophile #literature #vintage #firstedition",
            "Nature has a way of putting everything into perspective. Took a digital detox this weekend and spent two full days hiking through the mountains. No phone, no notifications, just the sound of birds and rustling leaves. Came back feeling more refreshed than I have in months.\n\n#nature #hiking #mountains #digitaldetox #outdoors #mindfulness #peace #naturephotography",
            "Three years ago I picked up a camera for the first time. Today I'm shooting my first professional campaign. The journey hasn't been easy — rejection after rejection, countless hours of practice, and moments of serious self-doubt. But here we are.\n\n#photography #growth #career #dreams #photographer #campaign #professional #nevergiveup",
            "Sunday brunch with the crew 🥂 We've been doing this every month for five years now and it's become our sacred tradition. Life gets busy, schedules get crazy, but we always make time for these moments together. Grateful for friendships that stand the test of time.\n\n#brunch #friends #friendship #sundayfunday #grateful #traditions #squad #love"
        ]

        let aspectRatios: [CGFloat] = [1.0, 0.8, 1.78]
        let imageIds = Array(10...50)
        var imageIdIndex = 0
        var videoURLIndex = 0
        var longCaptionIndex = 0

        // 12 image posts
        for i in 0..<12 {
            let user = users[i % users.count]
            let imageId = imageIds[imageIdIndex % imageIds.count]
            imageIdIndex += 1
            let ratio = aspectRatios[i % aspectRatios.count]

            let width = 1080
            let height: Int
            if ratio == 1.0 {
                height = 1080
            } else if ratio == 0.8 {
                height = 1350
            } else {
                height = 608
            }

            let mediaURL = URL(string: "https://picsum.photos/id/\(imageId)/\(width)/\(height)")!
            let caption: String
            if i % 3 == 0 {
                caption = longCaptions[longCaptionIndex % longCaptions.count]
                longCaptionIndex += 1
            } else {
                caption = shortCaptions[i % shortCaptions.count]
            }

            let post = FeedPost(
                id: "img_\(i)",
                user: user,
                mediaType: .image,
                mediaURL: mediaURL,
                thumbnailURL: nil,
                aspectRatio: ratio,
                caption: caption,
                isLiked: Bool.random(),
                likeCount: Int.random(in: 42...15000),
                commentCount: Int.random(in: 0...500),
                createdAt: Date().addingTimeInterval(-Double.random(in: 3600...86400 * 7))
            )
            posts.append(post)
        }

        // 8 video posts
        for i in 0..<8 {
            let user = users[(i + 5) % users.count]
            let videoURL = URL(string: videoURLs[videoURLIndex % videoURLs.count])!
            videoURLIndex += 1
            let thumbId = imageIds[(imageIdIndex + i) % imageIds.count]
            let ratio = aspectRatios[i % aspectRatios.count]

            let thumbWidth = 1080
            let thumbHeight: Int
            if ratio == 1.0 {
                thumbHeight = 1080
            } else if ratio == 0.8 {
                thumbHeight = 1350
            } else {
                thumbHeight = 608
            }

            let thumbnailURL = URL(string: "https://picsum.photos/id/\(thumbId)/\(thumbWidth)/\(thumbHeight)")
            let caption: String
            if i % 2 == 0 {
                caption = longCaptions[longCaptionIndex % longCaptions.count]
                longCaptionIndex += 1
            } else {
                caption = shortCaptions[(i + 4) % shortCaptions.count]
            }

            let post = FeedPost(
                id: "vid_\(i)",
                user: user,
                mediaType: .video,
                mediaURL: videoURL,
                thumbnailURL: thumbnailURL,
                aspectRatio: ratio,
                caption: caption,
                isLiked: Bool.random(),
                likeCount: Int.random(in: 100...50000),
                commentCount: Int.random(in: 10...1000),
                createdAt: Date().addingTimeInterval(-Double.random(in: 3600...86400 * 7))
            )
            posts.append(post)
        }

        posts.shuffle()
        return posts
    }

    private static func generateUsers() -> [FeedUser] {
        let usernames = [
            "sarah.designs",
            "mike_travels",
            "foodie.alex",
            "fitness.kate",
            "urban.lens",
            "nomad.jake",
            "chef.maria",
            "code.ninja",
            "style.emma",
            "adventure.tom",
            "art.by.luna",
            "digital.dave",
            "nature.grace",
            "daily.carlos",
            "photo.nina"
        ]

        return usernames.enumerated().map { index, username in
            FeedUser(
                id: "user_\(index)",
                username: username,
                avatarURL: URL(string: "https://i.pravatar.cc/150?u=\(username)"),
                isVerified: index < 4
            )
        }
    }
}
