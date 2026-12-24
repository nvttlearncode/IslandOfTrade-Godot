extends Node
## Autoload: kho mẫu câu dự báo (flavor text) cho từng vùng.
## Mỗi mẫu là 1 sự kiện gợi ý chung chung, gắn với các mặt hàng bị ảnh hưởng ngầm.
## Bạn có thể bổ sung thêm câu mới vào các mảng bên dưới bất cứ lúc nào.

class ForecastTemplate:
	var text: String
	var affected_items: Array

	func _init(p_text: String, p_items: Array) -> void:
		text = p_text
		affected_items = p_items

var templates_by_region: Dictionary = {}
var global_templates: Array = []

func _ready() -> void:
	templates_by_region["china"] = [
		ForecastTemplate.new(
			"Trung Quốc chịu ảnh hưởng bởi bão lớn, nông sản của người dân mất trắng, kho lương thực cạn kiệt.",
			["rice", "cotton"]
		),
		ForecastTemplate.new(
			"Triều đình Trung Quốc vừa ban lệnh mở rộng con đường tơ lụa ra biển.",
			["silk"]
		),
		ForecastTemplate.new(
			"Các đồn trà nổi tiếng vùng Phúc Kiến vừa cho một vụ mùa bội thu chưa từng có.",
			["tea"]
		),
		ForecastTemplate.new(
			"Mùa đông năm nay đến sớm hơn dự đoán, nhu cầu sưởi ấm trong dân chúng tăng cao.",
			["coal"]
		),
		ForecastTemplate.new(
			"Một trận dịch bệnh trên gia súc khiến việc vận chuyển nông sản trong nước bị đình trệ.",
			["rice", "tea"]
		),
	]

	templates_by_region["arabia"] = [
		ForecastTemplate.new(
			"Các thương nhân Ả Rập đồn rằng một mỏ bạc mới vừa được phát hiện, thị trường bạc đang xáo trộn.",
			["silver"]
		),
		ForecastTemplate.new(
			"Một đoàn lữ hành lớn vừa mang dược liệu quý từ sa mạc trở về kinh đô.",
			["medicine"]
		),
		ForecastTemplate.new(
			"Các đoàn thương buôn từ phương Đông vừa cập bến, mang theo vô số gia vị quý hiếm.",
			["spice"]
		),
		ForecastTemplate.new(
			"Xung đột giữa các bộ lạc vùng sa mạc đang leo thang, nhu cầu vũ khí tăng vọt.",
			["weapon"]
		),
		ForecastTemplate.new(
			"Một vị vương công địa phương vừa hạ lệnh xây dựng một cung điện dát vàng mới.",
			["gold"]
		),
	]

	templates_by_region["africa"] = [
		ForecastTemplate.new(
			"Một mỏ vàng mới được đồn thổi tìm thấy sâu trong lục địa Châu Phi.",
			["gold"]
		),
		ForecastTemplate.new(
			"Vụ mùa cà phê năm nay thất thu do hạn hán kéo dài.",
			["coffee"]
		),
		ForecastTemplate.new(
			"Những khu chợ ven bờ biển đang tấp nập gia vị lạ được mang ra từ nội địa.",
			["spice"]
		),
		ForecastTemplate.new(
			"Mùa mưa năm nay đến đúng hẹn, các đồn điền cà phê hứa hẹn một vụ bội thu.",
			["coffee"]
		),
		ForecastTemplate.new(
			"Tin đồn về một vùng đất mới giàu khoáng sản đang lan truyền khắp các bến cảng.",
			["gold"]
		),
	]

	templates_by_region["europe"] = [
		ForecastTemplate.new(
			"Nhà vua Charles đệ nhị đang âm mưu chuẩn bị một cuộc viễn chinh sang phương Đông.",
			["weapon", "gunpowder"]
		),
		ForecastTemplate.new(
			"Giới quý tộc Châu Âu đang đua nhau xây những cung điện tráng lệ mới.",
			["wood", "glassware"]
		),
		ForecastTemplate.new(
			"Vụ nho năm nay ở các vùng miền Nam được mùa lớn, các hầm rượu đều chật kín.",
			["wine"]
		),
		ForecastTemplate.new(
			"Giới quý tộc đang phát cuồng vì trào lưu sưu tầm đồng hồ cơ tinh xảo.",
			["clock"]
		),
		ForecastTemplate.new(
			"Căng thẳng giữa các vương triều đang gia tăng, các xưởng đúc vũ khí làm việc suốt ngày đêm.",
			["weapon", "gunpowder"]
		),
	]

	templates_by_region["america"] = [
		ForecastTemplate.new(
			"Các đồn điền thuốc lá ở thuộc địa vừa cho một vụ mùa bội thu.",
			["tobacco"]
		),
		ForecastTemplate.new(
			"Một cơn bão nhiệt đới vừa quét qua các đồn điền mía đường, gây thiệt hại nặng.",
			["sugar"]
		),
		ForecastTemplate.new(
			"Các đồn điền bông ở thuộc địa vừa trải qua một vụ thu hoạch kỷ lục.",
			["cotton"]
		),
		ForecastTemplate.new(
			"Nhu cầu đóng tàu mới tăng vọt khiến các xưởng gỗ làm việc hết công suất.",
			["wood"]
		),
		ForecastTemplate.new(
			"Một mỏ bạc mới vừa được khai thác ở vùng núi phía Tây thuộc địa.",
			["silver"]
		),
	]

	templates_by_region["india"] = [
		ForecastTemplate.new(
			"Hoàng gia đang tổ chức đại lễ, nhu cầu trang sức và gia vị quý tăng vọt.",
			["jewelry", "spice"]
		),
		ForecastTemplate.new(
			"Mùa trà năm nay đến sớm hơn thường lệ, các đồn điền dồi dào sản lượng.",
			["tea"]
		),
		ForecastTemplate.new(
			"Các xưởng dệt lụa vùng Bengal vừa cho ra những tấm lụa đẹp nhất trong nhiều năm.",
			["silk"]
		),
		ForecastTemplate.new(
			"Mùa mưa thuận lợi giúp các cánh đồng bông nở rộ khắp vùng.",
			["cotton"]
		),
		ForecastTemplate.new(
			"Một vị tiểu vương vừa đặt hàng số lượng lớn gia vị và trang sức cho lễ cưới hoàng gia.",
			["spice", "jewelry"]
		),
	]

	# Tin toàn cầu tạo thêm ngữ cảnh chung, để giá hàng hóa không chỉ xoay quanh vàng.
	global_templates = [
		ForecastTemplate.new(
			"Một mùa bão lớn làm nhiều tuyến biển bị chậm, hàng thiết yếu và vật tư đóng tàu được săn đón.",
			["rice", "medicine", "wood"]
		),
		ForecastTemplate.new(
			"Các ngân khố châu Âu đang gom kim loại quý để đúc tiền, nhưng nguồn cung trên tàu bị giới hạn.",
			["gold", "silver"]
		),
		ForecastTemplate.new(
			"Một cuộc xung đột mới khiến các xưởng vũ khí tăng ca, kéo theo nhu cầu thuốc súng và than.",
			["weapon", "gunpowder", "coal"]
		),
		ForecastTemplate.new(
			"Mùa lễ hội lan qua các cảng lớn, rượu, gia vị và đồ trang sức được các thương nhân săn tìm.",
			["wine", "spice", "jewelry"]
		),
		ForecastTemplate.new(
			"Các tuyến thương mại mới mở giúp hàng dệt và cà phê đến nhiều cảng hơn, thị trường trở nên sôi động.",
			["silk", "cotton", "coffee"]
		),
		ForecastTemplate.new(
			"Một đợt dịch bệnh khiến các thành phố tăng dự trữ thuốc men và đường để chăm sóc người dân.",
			["medicine", "sugar"]
		),
	]

func get_random_template(region_id: String) -> Variant:
	var pool: Array = templates_by_region.get(region_id, [])
	if pool.is_empty():
		return null
	return pool[randi() % pool.size()]

func get_random_global_template() -> Variant:
	if global_templates.is_empty():
		return null
	return global_templates[randi() % global_templates.size()]
